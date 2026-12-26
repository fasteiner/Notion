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

Describe "Remove-NotionBlock" {
    InModuleScope $moduleName {
        BeforeEach {
            Mock Invoke-NotionApiCall { [pscustomobject]@{ object = "block"; id = "b1"; type = "divider"; divider = @{}; in_trash = $true } }
        }

        It "Should move a block to the trash, given <how>" -ForEach @(
            @{ how = "by id"; run = { Remove-NotionBlock -BlockId "b1" -Confirm:$false } }
            @{ how = "as an id from the pipeline"; run = { "b1" | Remove-NotionBlock -Confirm:$false } }
            @{ how = "as an object with an id"; run = { [pscustomobject]@{ BlockId = "b1" } | Remove-NotionBlock -Confirm:$false } }
            @{ how = "as a block"; run = { $block = New-NotionDividerBlock; $block.id = "b1"; $block | Remove-NotionBlock -Confirm:$false } }
        ) {
            (& $run).in_trash | Should -BeTrue
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $uri -eq "/blocks/b1" -and $method -eq "DELETE" }
        }

        It "Should send nothing with -WhatIf" {
            Remove-NotionBlock -BlockId "b1" -WhatIf | Should -BeNullOrEmpty
            Should -Invoke Invoke-NotionApiCall -Times 0 -Exactly
        }

        It "Should return nothing if the request fails" {
            Mock Invoke-NotionApiCall { return $null }
            Remove-NotionBlock -BlockId "b1" -Confirm:$false | Should -BeNullOrEmpty
        }
    }
}
