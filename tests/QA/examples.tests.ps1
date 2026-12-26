<#
    Every example in the help, the README, the wiki and docs has to run. Notion's answers are made
    up here, no token is needed. An example may use $pageId, $databaseId and $blockId without
    setting them; everything else it brings itself.

    Examples that do not run yet are listed in known-gaps.psd1 (BrokenExample). A new one that does
    not run fails the test. One that runs again, or is gone, is only a warning: take it off the list.
#>
BeforeDiscovery {
    $projectPath = "$PSScriptRoot/../.." | Convert-Path
    Import-Module -Name "$PSScriptRoot/../Helpers/NotionExample.psm1" -Force
    $broken = (Import-PowerShellDataFile -Path "$PSScriptRoot/known-gaps.psd1").BrokenExample
    $examples = @(Get-NotionExample -ProjectPath $projectPath)
    $testCases = $examples.ForEach({ @{ Name = $_.Name; Code = $_.Code; Broken = $_.Name -in $broken } })
    foreach ($name in $broken.Where({ $_ -notin $examples.Name }))
    {
        Write-Warning -Message "The example '$name' is gone: take it off BrokenExample in tests/QA/known-gaps.psd1"
    }
}

Describe 'Examples' -Tag 'helpQuality' {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../Helpers/NotionExample.psm1" -Force
        $manifest = Get-ChildItem -Path "$PSScriptRoot/../../output/module/Notion" -Filter 'Notion.psd1' -Recurse |
            Sort-Object -Property LastWriteTime | Select-Object -Last 1
        Start-NotionExample -ModulePath $manifest.FullName
    }

    AfterAll {
        Stop-NotionExample
    }

    It 'Should run: <Name>' -ForEach $testCases {
        $problem = Invoke-NotionExample -Code $Code
        if (-not $Broken)
        {
            $problem | Should -BeNullOrEmpty -Because "this example has to run:`n$Code`n"
        }
        elseif (-not $problem)
        {
            Write-Warning -Message "The example '$Name' runs now: take it off BrokenExample in tests/QA/known-gaps.psd1"
        }
    }
}
