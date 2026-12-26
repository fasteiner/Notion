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

Describe "Get-NotionBlockChildLimit" {
    InModuleScope $moduleName {
        It "Should keep <expected> of the children (<type>, level <level>: <children>)" -ForEach @(
            @{ type = "toggle"; level = 1; children = @("divider", "table"); expected = 2 }
            @{ type = "toggle"; level = 2; children = @("divider", "table"); expected = 1 }
            @{ type = "toggle"; level = 1; children = @("divider", "column_list"); expected = 1 }
            @{ type = "toggle"; level = 1; children = @("column_list"); expected = 0 }
            @{ type = "toggle"; level = 3; children = @("divider"); expected = 0 }
            @{ type = "column"; level = 2; children = @("table", "table"); expected = 1 }
            @{ type = "toggle"; level = 2; children = @("divider", "tab"); expected = 1 }
            @{ type = "tab"; level = 3; children = @("paragraph", "paragraph"); expected = 2 }
            @{ type = "column"; level = 3; children = @("divider", "divider"); expected = 1 }
            @{ type = "table"; level = 3; children = @("table_row", "table_row"); expected = 2 }
        ) {
            $list = $children.ForEach({ [pscustomobject]@{ type = $_ } })
            Get-NotionBlockChildLimit -Type $type -Children $list -Level $level -MaxLevel 2 | Should -Be $expected
        }

        It "Should never keep more than 100" {
            $list = (1..150).ForEach({ [pscustomobject]@{ type = "divider" } })
            Get-NotionBlockChildLimit -Type "toggle" -Children $list -Level 1 -MaxLevel 2 | Should -Be 100
        }

        It "Should keep one row of a table inside a column if the request is too large" {
            $list = (1..5).ForEach({ [pscustomobject]@{ type = "table_row" } })
            Get-NotionBlockChildLimit -Type "table" -Children $list -Level 3 -MaxLevel 1 | Should -Be 1
            Get-NotionBlockChildLimit -Type "table" -Children $list -Level 1 -MaxLevel 1 | Should -Be 5
        }
    }
}
