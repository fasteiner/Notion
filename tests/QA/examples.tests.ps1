<#
    Every example in the help, the README, the wiki and docs has to run. Notion's answers are made
    up here, no token is needed. An example may use $pageId, $databaseId and $blockId without
    setting them; everything else it brings itself.

    Examples that do not run yet are listed in known-gaps.psd1 (BrokenExample). The list only gets
    shorter: whoever repairs an example takes it off.
#>
BeforeDiscovery {
    $projectPath = "$PSScriptRoot/../.." | Convert-Path
    Import-Module -Name "$PSScriptRoot/../Helpers/NotionExample.psm1" -Force
    $broken = (Import-PowerShellDataFile -Path "$PSScriptRoot/known-gaps.psd1").BrokenExample
    $examples = @(Get-NotionExample -ProjectPath $projectPath)
    $testCases = $examples.ForEach({ @{ Name = $_.Name; Code = $_.Code; Broken = $_.Name -in $broken } })
    $gone = @($broken.Where({ $_ -notin $examples.Name }))
}

Describe 'Examples' -Tag 'helpQuality' {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../Helpers/NotionTest.psm1" -Force
        Import-Module -Name "$PSScriptRoot/../Helpers/NotionExample.psm1" -Force
        Import-NotionTestModule
        Start-NotionExample -ModulePath "$((Get-Module -Name Notion).ModuleBase)/Notion.psd1"
    }

    AfterAll {
        Stop-NotionExample
        Import-NotionTestModule # for the tests after this one
    }

    It 'Should run: <Name>' -ForEach $testCases {
        $problem = Invoke-NotionExample -Code $Code
        if ($Broken)
        {
            $problem | Should -Not -BeNullOrEmpty -Because "$Name runs now: take it off tests/QA/known-gaps.psd1"
        }
        else
        {
            $problem | Should -BeNullOrEmpty -Because "this example has to run:`n$Code`n"
        }
    }

    It 'Should not list examples that are gone' -TestCases @{ Gone = $gone } {
        $Gone | Should -BeNullOrEmpty -Because 'they are no longer there: take them off tests/QA/known-gaps.psd1'
    }
}
