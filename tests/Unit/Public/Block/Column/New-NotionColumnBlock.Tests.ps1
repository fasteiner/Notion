# FILE: Column/New-NotionColumnBlock.Tests.ps1
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path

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

Describe "New-NotionColumnBlock" {
    InModuleScope $moduleName {
        It "Should create an empty column block" {
            $result = New-NotionColumnBlock

            $result | Should -BeOfType "notion_column_block"
            $result.type | Should -Be ([notion_blocktype]::column)
        }

        It "Should keep its children" {
            $result = New-NotionColumnBlock -Children (New-NotionParagraphBlock -RichText "a"), (New-NotionDividerBlock)
            $result.column.children.Count | Should -Be 2
            $result.column.children[0].paragraph.rich_text[0].plain_text | Should -Be "a"
        }
    }
}
