Describe 'The process the examples run in' {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../Helpers/NotionExample.psm1" -Force
        $manifest = Get-ChildItem -Path "$PSScriptRoot/../../output/module/Notion" -Filter 'Notion.psd1' -Recurse |
            Sort-Object -Property LastWriteTime | Select-Object -Last 1
        Start-NotionExample -ModulePath $manifest.FullName
    }

    AfterAll { Stop-NotionExample }

    It 'Should answer a direct call of the API command itself' {
        Invoke-NotionExample -Code 'if ((Invoke-NotionApiCall -uri "/users").name -ne "Example") { throw "not answered here" }' |
            Should -BeNullOrEmpty
    }

    It 'Should answer a call from inside the module itself' {
        Invoke-NotionExample -Code 'if ((Get-NotionUser -UserId "me").name -ne "Example") { throw "not answered here" }' |
            Should -BeNullOrEmpty
    }

    It 'Should have no address of the real Notion' {
        Invoke-NotionExample -Code '& (Get-Module Notion) { if ($script:NotionApiUri -notlike "http://localhost:*") { throw $script:NotionApiUri } }' |
            Should -BeNullOrEmpty
    }
}
