Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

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

Describe "Update-NotionBlock" {
    InModuleScope $moduleName {
        BeforeEach {
            Mock Invoke-NotionApiCall { [pscustomobject]@{ object = "block"; id = "b1"; type = "divider"; divider = @{} } }
        }

        It "Should not send the width and the rows of a table" {
            $table = New-NotionTableBlock -TableData @(, @("a", "b"))
            $table.id = "b1"
            $null = $table | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $uri -eq "/blocks/b1" -and $method -eq "PATCH" -and -not $body.table.PSObject.Properties["table_width"] -and -not $body.table.PSObject.Properties["children"]
            }
        }

        It "Should send nothing with -WhatIf" {
            Update-NotionBlock -BlockId "b1" -Properties @{ divider = @{} } -WhatIf | Should -BeNullOrEmpty
            Should -Invoke Invoke-NotionApiCall -Times 0 -Exactly
        }

        It "Should return nothing if the request fails" {
            Mock Invoke-NotionApiCall { return $null }
            Update-NotionBlock -BlockId "b1" -Properties @{ divider = @{} } | Should -BeNullOrEmpty
        }
    }
}
