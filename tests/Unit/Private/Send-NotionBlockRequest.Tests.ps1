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

Describe "Send-NotionBlockRequest" {
    InModuleScope $moduleName {
        It "Should return the answers, and no problem" {
            Mock Invoke-NotionApiCall { $body.children }
            $result = Send-NotionBlockRequest -ParentId "p" -Children (New-NotionDividerBlock).ToRequest()
            $result.Added.Count | Should -Be 1
            $result.Problem | Should -BeNullOrEmpty
            $result.Cause | Should -BeNullOrEmpty
        }

        It "Should not throw if a request fails with a terminating error" {
            Mock Invoke-NotionApiCall { throw "broken" }
            $result = Send-NotionBlockRequest -ParentId "p" -Children (New-NotionDividerBlock).ToRequest()
            $result.Added.Count | Should -Be 0
            $result.Problem | Should -Be "No block was added."
            "$($result.Cause)" | Should -Be "broken"
        }
    }
}
