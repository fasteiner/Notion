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

Describe "Measure-NotionBlockRequest" {
    InModuleScope $moduleName {
        It "Should count the blocks on every level" {
            $block = New-NotionToggleBlock -RichText "a" -Children (New-NotionDividerBlock), (New-NotionToggleBlock -RichText "b" -Children (New-NotionDividerBlock))
            Measure-NotionBlockRequest -Block $block.ToRequest(), (New-NotionDividerBlock).ToRequest() | Should -Be 5
        }

        It "Should count nothing in an empty list" {
            Measure-NotionBlockRequest -Block @() | Should -Be 0
        }
    }
}
