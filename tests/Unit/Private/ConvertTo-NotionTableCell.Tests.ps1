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
    }
}
