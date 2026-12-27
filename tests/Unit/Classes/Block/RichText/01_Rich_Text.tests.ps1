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

        # The examples of Notion leave out the type
        It "Should recognise <Type> without a type, given as <Form>" -ForEach @(
            foreach ($form in "a hashtable", "an object from JSON")
            {
                @{ Form = $form; Type = "text"; Json = '{"text":{"content":"Avocado"},"annotations":{"bold":true}}' }
                @{ Form = $form; Type = "equation"; Json = '{"equation":{"expression":"E = mc^2"},"annotations":{"bold":true}}' }
                @{ Form = $form; Type = "mention"; Json = '{"mention":{"type":"page","page":{"id":"p1"}},"annotations":{"bold":true}}' }
                @{ Form = $form; Type = "mention"; Json = '{"mention":{"page":{"id":"p1"}},"annotations":{"bold":true}}' }
            }
        ) {
            $value = $Json | ConvertFrom-Json -AsHashtable:($Form -eq "a hashtable")

            $text = [rich_text]::ConvertFromObject($value)

            $text.type | Should -Be $Type
            $text.annotations.bold | Should -BeTrue
            $request = $text.ToRequest()
            "$($request.text.content)$($request.equation.expression)$($request.mention.page.id)" | Should -BeIn "Avocado", "E = mc^2", "p1"
        }

        It "Should throw for <Name>" -ForEach @(
            @{ Name = "two contents without a type"; Value = @{ text = @{ content = "a" }; equation = @{ expression = "b" } } }
            @{ Name = "a text that is null"; Value = @{ text = $null } }
            @{ Name = "a mention without a known target"; Value = @{ mention = @{ foo = @{ id = "1" } } } }
            @{ Name = "a mention with two targets"; Value = @{ mention = @{ page = @{ id = "1" }; database = @{ id = "2" } } } }
        ) {
            { [rich_text]::ConvertFromObject($Value) } | Should -Throw "*type*"
        }

        It "Should not write a warning for nested objects" {
            $value = '{"type":"mention","mention":{"type":"user","user":{"id":"1","person":{"email":"a@example.com"}}},"plain_text":"@A"}' | ConvertFrom-Json

            $output = [rich_text]::ConvertFromObject($value) 3>&1

            @($output).Count | Should -Be 1
        }
    }

    Context "ConvertFromObjects" {
        It "Should turn values into the same text on a computer with the culture <_>" -ForEach @("en-US", "de-AT") {
            $values = @(0, 1.5, [decimal]1234.5, $true, [datetime]::new(2026, 12, 26), [datetime]::new(2026, 12, 26, 17, 5, 0))
            $expected = @("0", "1.5", "1234.5", "True", "2026-12-26", "2026-12-26 17:05")
            $culture = [cultureinfo]::CurrentCulture
            try
            {
                [cultureinfo]::CurrentCulture = $_

                [rich_text]::ConvertFromObjects($values).text.content | Should -Be $expected
                $values.ForEach({ [rich_text_text]::new($_).plain_text }) | Should -Be $expected
                [notion_table_row_block]::new($values).table_row.cells.ForEach({ $_[0].plain_text }) | Should -Be $expected
            }
            finally
            {
                [cultureinfo]::CurrentCulture = $culture
            }
        }

        It "Should throw for an object that is no rich text" {
            { [rich_text]::ConvertFromObjects(@("a", @{ content = "lost" })) } | Should -Throw "*type*"
        }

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

        It "Should set the named formats" {
            [notion_annotation]::new("bold").bold | Should -BeTrue
            $annotation = [notion_annotation]::new(@("Italic", "code"))
            $annotation.italic | Should -BeTrue
            $annotation.code | Should -BeTrue
            $annotation.bold | Should -BeFalse
            [rich_text_text]::new("a", "bold").annotations.bold | Should -BeTrue
        }

        It "Should throw for an unknown name" {
            { [notion_annotation]::new("bald") } | Should -Throw "*bald*"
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

        It "Should not send a link that was removed" {
            $value = '{"type":"text","text":{"content":"a","link":{"url":"https://example.com"}},"plain_text":"a","href":"https://example.com"}' | ConvertFrom-Json
            $text = [rich_text]::ConvertFromObject($value)

            $text.text.link = $null

            ConvertTo-RequestJson $text | Should -BeExactly '{"type":"text","text":{"content":"a"}}'
        }

        It "Should send an equation" {
            ConvertTo-RequestJson ([rich_text_equation]::new("E = mc^2")) | Should -BeExactly '{"type":"equation","equation":{"expression":"E = mc^2"}}'
        }

        It "Should send plain_text when there is no content object" {
            ConvertTo-RequestJson ([rich_text]::new("text", $null, "a")) | Should -BeExactly '{"type":"text","text":{"content":"a"}}'
        }
    }
}
