Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop
}

Describe "rich_text" {
    Context "ConvertFromObject" {
        It "Should return an existing <Type> object unchanged" -ForEach @(
            @{ Type = "text" }
            @{ Type = "equation" }
        ) {
            $text = $Type -eq "text" ? [rich_text_text]::new("a") : [rich_text_equation]::new("a")

            [object]::ReferenceEquals([rich_text]::ConvertFromObject($text), $text) | Should -BeTrue
        }

        It "Should convert a string" {
            $text = [rich_text]::ConvertFromObject("Hello")

            $text | Should -BeOfType "rich_text_text"
            $text.text.content | Should -Be "Hello"
        }

        It "Should keep plain_text, href and annotations of an equation" {
            $value = '{"type":"equation","equation":{"expression":"E = mc^2"},"annotations":{"bold":false,"italic":false,"strikethrough":false,"underline":false,"code":false,"color":"blue"},"plain_text":"E = mc^2","href":"https://example.com"}' | ConvertFrom-Json

            $result = [rich_text]::ConvertFromObject($value) | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json

            $result.type | Should -Be "equation"
            $result.equation.expression | Should -Be "E = mc^2"
            $result.plain_text | Should -Be "E = mc^2"
            $result.href | Should -Be "https://example.com"
            $result.annotations.color | Should -Be "blue"
        }

        It "Should return null for null and an empty string" {
            [rich_text]::ConvertFromObject($null) | Should -Be $null
            [rich_text]::ConvertFromObject("") | Should -Be $null
        }

        It "Should throw for an unknown type" {
            { [rich_text]::ConvertFromObject(@{ type = "brand_new" }) } | Should -Throw "*brand_new*"
        }

        It "Should throw for an object without a type" {
            { [rich_text]::ConvertFromObject(@{ content = "lost" }) } | Should -Throw "*type*"
        }

        It "Should not write a warning for nested objects" {
            $value = '{"type":"mention","mention":{"type":"user","user":{"id":"1","person":{"email":"a@example.com"}}},"plain_text":"@A"}' | ConvertFrom-Json

            $output = [rich_text]::ConvertFromObject($value) 3>&1

            @($output).Count | Should -Be 1
        }
    }

    Context "ConvertFromObjects" {
        It "Should leave out null and empty strings" {
            [rich_text]::ConvertFromObjects(@("a", $null, "", "b")).plain_text | Should -Be @("a", "b")
            [rich_text]::ConvertFromObjects($null).Count | Should -Be 0
        }
    }

    Context "Annotations" {
        It "Should use the default color when no color is given" {
            [notion_annotation]::new(@{ bold = $true }).color | Should -Be "default"
            [notion_annotation]::ConvertFromObject(@{ bold = $true }).color | Should -Be "default"
        }
    }

    Context "ToRequest" {
        BeforeAll {
            function ConvertTo-RequestJson
            {
                param ($Text)

                return $Text.ToRequest() | ConvertTo-Json -Depth 20 -Compress
            }
        }

        It "Should send type, content and annotations of a text, but no read-only fields" {
            $value = '{"type":"text","text":{"content":"a","link":null},"annotations":{"bold":true,"italic":false,"strikethrough":false,"underline":false,"code":false,"color":"blue"},"plain_text":"a","href":null}' | ConvertFrom-Json

            ConvertTo-RequestJson ([rich_text]::ConvertFromObject($value)) |
                Should -BeExactly '{"type":"text","text":{"content":"a"},"annotations":{"bold":true,"italic":false,"strikethrough":false,"underline":false,"code":false,"color":"blue"}}'
        }

        It "Should send a link as an object" {
            $value = '{"type":"text","text":{"content":"a","link":{"url":"https://example.com"}},"plain_text":"a","href":"https://example.com"}' | ConvertFrom-Json

            ConvertTo-RequestJson ([rich_text]::ConvertFromObject($value)) |
                Should -BeExactly '{"type":"text","text":{"content":"a","link":{"url":"https://example.com"}}}'
        }

        It "Should send the link of a text that was created with new()" {
            [rich_text_text]::new("a", $null, "https://example.com").ToRequest().text.link.url | Should -Be "https://example.com"
        }

        It "Should send an equation" {
            ConvertTo-RequestJson ([rich_text_equation]::new("E = mc^2")) | Should -BeExactly '{"type":"equation","equation":{"expression":"E = mc^2"}}'
        }

        It "Should send plain_text when there is no content object" {
            ConvertTo-RequestJson ([rich_text]::new("text", $null, "a")) | Should -BeExactly '{"type":"text","text":{"content":"a"}}'
        }
    }

    Context "ConvertFromMarkdown" {
        It "Should create sendable text objects with annotations" {
            $texts = [rich_text]::ConvertFromMarkdown("a **b** *c* ``d``")

            $texts.ForEach({ $_.GetType().Name }) | Select-Object -Unique | Should -Be "rich_text_text"
            $texts.text.content | Should -Be @("a ", "b", " ", "c", " ", "d")
            $texts[1].annotations.bold | Should -BeTrue
            $texts[3].annotations.italic | Should -BeTrue
            $texts[5].annotations.code | Should -BeTrue
        }

        It "Should create a link" {
            $text = [rich_text]::ConvertFromMarkdown("[Notion](https://notion.com)")

            $text.text.content | Should -Be "Notion"
            $text.href | Should -Be "https://notion.com"
        }

        It "Should create an equation" {
            [rich_text]::ConvertFromMarkdown('$$E = mc^2$$').equation.expression | Should -Be "E = mc^2"
        }

        It "Should create a user mention from an id" {
            $texts = [rich_text]::ConvertFromMarkdown("Hi @b2e19928-b427-4aad-9a9d-fde65479b1d9")

            $texts[1].mention.user.id | Should -Be "b2e19928-b427-4aad-9a9d-fde65479b1d9"
        }

        It "Should not lose a character of <_>" -ForEach @('5 * 3 $ [x] ` @', "mail a@example.com", "two`nlines", "@name") {
            ([rich_text]::ConvertFromMarkdown($_).plain_text -join "") | Should -BeExactly $_
        }
    }
}
