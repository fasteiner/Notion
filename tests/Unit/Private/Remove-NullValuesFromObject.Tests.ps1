Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop
}

Describe "Remove-NullValuesFromObject" {
    InModuleScope $moduleName {
        It "Should remove null, empty strings and empty arrays, but keep false and 0" {
            $result = [PSCustomObject]@{ a = $null; b = ""; c = @(); d = $false; e = 0; f = "x" } | Remove-NullValuesFromObject

            $result.PSObject.Properties.Name | Should -Be @("d", "e", "f")
        }

        It "Should clean nested objects and keep empty objects" {
            $result = @{ divider = @{}; page = @{ id = "1"; title = $null } } | Remove-NullValuesFromObject

            $result | ConvertTo-Json -Compress -Depth 5 | ConvertFrom-Json -AsHashtable | ForEach-Object {
                $_.divider.Count | Should -Be 0
                $_.ContainsKey("divider") | Should -BeTrue
                $_.page.Keys | Should -Be @("id")
            }
        }

        It "Should keep the values of an array of strings and numbers" {
            $result = @{ tags = @("admin", $null, "user"); numbers = @(1, 2) } | Remove-NullValuesFromObject

            $result.tags | Should -Be @("admin", "user")
            $result.numbers | Should -Be @(1, 2)
        }

        It "Should keep the cells of a table row" {
            $row = [notion_table_row_block]::new(@(@([rich_text_text]::new("a"), [rich_text_text]::new("b")), $null, "c"))

            $result = @{ children = @($row) } | Remove-NullValuesFromObject | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -Depth 20

            $cells = $result.children[0].table_row.cells
            $cells.Count | Should -Be 3
            $cells[0].text.content | Should -Be @("a", "b")
            $cells[1].Count | Should -Be 0
            $cells[2][0].text.content | Should -Be "c"
        }
    }
}
