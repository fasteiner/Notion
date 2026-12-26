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

Describe "Expand-NotionBlock" {
    InModuleScope $moduleName {
        BeforeEach {
            Mock Get-NotionBlockChildren { New-NotionDividerBlock }
        }

        It "Should read the children of a block that has some" {
            $block = New-NotionToggleBlock -RichText "a"
            $block.has_children = $true
            Expand-NotionBlock -Block $block -Depth 1
            $block.children[0] | Should -BeOfType "notion_divider_block"
        }

        It "Should read nothing for <reason>" -ForEach @(
            @{ reason = "a block without children"; has = $false; depth = 1 }, @{ reason = "the depth 0"; has = $true; depth = 0 }
        ) {
            $block = New-NotionToggleBlock -RichText "a"
            $block.has_children = $has
            Expand-NotionBlock -Block $block -Depth $depth
            Should -Invoke Get-NotionBlockChildren -Times 0 -Exactly
        }
    }
}
