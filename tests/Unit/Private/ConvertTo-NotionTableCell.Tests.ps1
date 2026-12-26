Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../.." | Convert-Path

    if (-not $ProjectName) {
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    Write-Debug "ProjectName: $ProjectName"
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop -PassThru
}

Describe "ConvertTo-NotionTableCell" {
    InModuleScope $moduleName {
        It "Should turn <name> into '<expected>'" -ForEach @(
            @{ name = "nothing"; value = $null; expected = "" }, @{ name = "a text"; value = "a"; expected = "a" }
            @{ name = "a number"; value = 3; expected = "3" }, @{ name = "a list"; value = @("a", 1); expected = "a, 1" }
        ) {
            ConvertTo-NotionTableCell -Value $value | Should -Be $expected
        }

        It "Should keep rich text objects" {
            $text = [rich_text_text]::new("a")
            ConvertTo-NotionTableCell -Value $text | Should -Be $text
            $cell = ConvertTo-NotionTableCell -Value @($text, "b")
            $cell.Count | Should -Be 2
            $cell[1].text.content | Should -Be "b"
        }

        It "Should read <name> as rich text" -ForEach @(
            @{ name = "a text without a type"; value = @{ text = @{ content = "a" } }; type = "text" }
            @{ name = "an equation without a type"; value = @{ equation = @{ expression = "a" } }; type = "equation" }
            @{ name = "a mention without a type"; value = @{ mention = @{ type = "page"; page = @{ id = "1" } } }; type = "mention" }
            @{ name = "an object with a type"; value = [pscustomobject]@{ type = "text"; text = [pscustomobject]@{ content = "a" } }; type = "text" }
            @{ name = "an object without a type"; value = [pscustomobject]@{ text = [pscustomobject]@{ content = "a" } }; type = "text" }
        ) {
            $cell = ConvertTo-NotionTableCell -Value $value
            $cell | Should -BeOfType "rich_text"
            $cell.type | Should -Be $type

            $cell = ConvertTo-NotionTableCell -Value @($value, "b")
            $cell.Count | Should -Be 2
            $cell[0].type | Should -Be $type
            $cell[1].text.content | Should -Be "b"
        }

        It "Should keep <name> as text" -ForEach @(
            @{ name = "an object of another type"; value = [pscustomobject]@{ type = "car"; text = "a" } }
            @{ name = "a hashtable of another type"; value = @{ type = "car" } }
            @{ name = "an object with a plain field text"; value = [pscustomobject]@{ text = "a" } }
            @{ name = "an object with two of the fields"; value = [pscustomobject]@{ text = @{ content = "a" }; equation = @{ expression = "b" } } }
            @{ name = "an object with other fields"; value = [pscustomobject]@{ a = 1 } }
        ) {
            ConvertTo-NotionTableCell -Value $value | Should -BeExactly "$value"
        }

        It "Should turn a value of the type <type> into '<expected>'" -ForEach @(
            @{ type = "version"; value = [version]"1.2.3"; expected = "1.2.3" }
            @{ type = "ipaddress"; value = [ipaddress]"192.0.2.1"; expected = "192.0.2.1" }
            @{ type = "char"; value = [char]"x"; expected = "x" }
            @{ type = "double"; value = 1234.5; expected = "1234.5" }
            @{ type = "enum"; value = [System.DayOfWeek]::Monday; expected = "Monday" }
        ) {
            ConvertTo-NotionTableCell -Value $value | Should -BeExactly $expected
        }

        It "Should write a date without a time as yyyy-MM-dd" -Skip:(-not ("System.DateOnly" -as [type])) {
            ConvertTo-NotionTableCell -Value ("System.DateOnly" -as [type])::new(2026, 1, 2) | Should -BeExactly "2026-01-02"
        }
    }
}
