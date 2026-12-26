Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    Write-Debug "ProjectName: $ProjectName"
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    $mut = Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop -PassThru
}

Describe "notion_code_block Tests" {
    Context "Constructor Tests" {
        It "Should create an empty notion_code_block" {
            $block = [notion_code_block]::new()
            $block | Should -BeOfType "notion_code_block"
            $block.type | Should -Be "code"
            ($block.code.GetType().Name) | Should -Be "code_structure"
            $block.code.rich_text | Should -BeNullOrEmpty
            $block.code.getLanguage() | Should -BeNullOrEmpty
        }

        It "Should create a notion_code_block with text and language" {
            $block = [notion_code_block]::new("Write-Host 'Hello'", "powershell")
            $block.code.rich_text[0].plain_text | Should -Be "Write-Host 'Hello'"
            $block.code.getLanguage() | Should -Be "powershell"
        }

        It "Should create a notion_code_block with text, caption and language" {
            $block = [notion_code_block]::new("Write-Host 'Hi'", "This is a caption", "powershell")
            $block.code.rich_text[0].plain_text | Should -Be "Write-Host 'Hi'"
            $block.code.caption[0].plain_text | Should -Be "This is a caption"
            $block.code.getLanguage() | Should -Be "powershell"
        }

        It "Should throw on invalid language" {
            { [notion_code_block]::new("code", "invalidLang") } | Should -Throw
        }
    }

    Context "ConvertFromObject Tests" {
        It "Should convert from object correctly" {
            $mock = [PSCustomObject]@{
                code = [PSCustomObject]@{
                    caption   = @([PSCustomObject]@{
                            type       = "text"
                            text       = @{ content = "Caption" }
                            plain_text = "Caption"
                        })
                    rich_text = @([PSCustomObject]@{
                            type       = "text"
                            text       = @{ content = "Code content" }
                            plain_text = "Code content"
                        })
                    language  = "python"
                }
            }
            $block = [notion_code_block]::ConvertFromObject($mock)
            $block | Should -BeOfType "notion_code_block"
            ($block.code.GetType().Name) | Should -Be "code_structure"
            $block.code.rich_text[0].plain_text | Should -Be "Code content"
            $block.code.caption[0].plain_text | Should -Be "Caption"
            $block.code.getLanguage() | Should -Be "python"
        }

        It "Should keep a language the module does not know when reading" {
            $value = '{"type":"code","code":{"caption":[],"rich_text":[{"type":"text","text":{"content":"x"},"plain_text":"x"}],"language":"brand new"}}' | ConvertFrom-Json

            $block = [notion_code_block]::ConvertFromObject($value)

            $block.code.getLanguage() | Should -Be "brand new"
            $block.code.rich_text[0].plain_text | Should -Be "x"
        }

        It "Should survive the round trip from JSON to class to JSON" {
            $value = '{"type":"code","code":{"caption":[{"type":"text","text":{"content":"Greeting"},"plain_text":"Greeting"}],"rich_text":[{"type":"text","text":{"content":"const a = 3"},"plain_text":"const a = 3"}],"language":"toml"}}' | ConvertFrom-Json

            $result = [notion_code_block]::ConvertFromObject($value) | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json

            $result.type | Should -Be "code"
            $result.code.language | Should -BeExactly "toml"
            $result.code.rich_text[0].text.content | Should -Be "const a = 3"
            $result.code.caption[0].text.content | Should -Be "Greeting"
        }
    }

    Context "Languages" {
        It "Should accept <_>" -ForEach @(
            "abc", "agda", "ascii art", "assembly", "bnf", "coq", "dhall", "ebnf", "hcl", "idris", "llvm ir",
            "mathematica", "notion formula", "purescript", "racket", "smalltalk", "solidity", "toml"
        ) {
            [notion_code_block]::new("x", $_).code.getLanguage() | Should -BeExactly $_
        }

        It "Should send the language in lower case, as the API requires it" {
            [notion_code_block]::new("x", "PowerShell").code.getLanguage() | Should -BeExactly "powershell"
            [notion_code_block]::new("x", "caption", "JSON").code.getLanguage() | Should -BeExactly "json"

            $block = [notion_code_block]::new("x", "json")
            $block.setLanguage("YAML")
            $block.getLanguage() | Should -BeExactly "yaml"
        }

        It "Should throw on an invalid language in setLanguage" {
            { [notion_code_block]::new("x", "json").setLanguage("invalidLang") } | Should -Throw "*invalidLang*"
        }
    }
}
