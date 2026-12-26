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

Describe "ConvertTo-NotionTableRowData" {
    InModuleScope $moduleName {
        It "Should return the names and one row per object, with an empty cell for a missing value" {
            $rows = ConvertTo-NotionTableRowData -InputObject ([pscustomobject]@{ B = 1; A = 2 }), ([pscustomobject]@{ A = 3; C = 4 })
            $rows.Count | Should -Be 3
            $rows[0] | Should -Be @("B", "A", "C")
            $rows[1] | Should -Be @(1, 2, $null)
            $rows[2] | Should -Be @($null, 3, 4)
        }

        It "Should sort the keys of a hashtable and keep the order of an ordered one" {
            (ConvertTo-NotionTableRowData -InputObject @{ B = 1; A = 2 })[0] | Should -Be @("A", "B")
            (ConvertTo-NotionTableRowData -InputObject ([ordered]@{ B = 1; A = 2 }))[0] | Should -Be @("B", "A")
        }

        It "Should read columns that are named like a property of a hashtable, given <kind>" -ForEach @(
            @{ kind = "hashtables"; row = @{ Keys = 1; Count = 2; Values = 3 } }
            @{ kind = "ordered hashtables"; row = [ordered]@{ Count = 2; Keys = 1; Values = 3 } }
            @{ kind = "objects"; row = [pscustomobject]@{ Count = 2; Keys = 1; Values = 3 } }
        ) {
            $rows = ConvertTo-NotionTableRowData -InputObject $row, $row
            $rows.Count | Should -Be 3
            $rows[0] | Should -Be @("Count", "Keys", "Values")
            $rows[1] | Should -Be @(2, 1, 3)
            $rows[2] | Should -Be @(2, 1, 3)
        }

        It "Should leave the cell empty if an object has no value for the column <_>" -ForEach @("Count", "Length") {
            $rows = ConvertTo-NotionTableRowData -InputObject ([pscustomobject]@{ Name = "a"; $_ = 2 }), ([pscustomobject]@{ Name = "b" })
            $rows[1] | Should -Be @("a", 2)
            $rows[2] | Should -Be @("b", $null)
        }
    }
}
