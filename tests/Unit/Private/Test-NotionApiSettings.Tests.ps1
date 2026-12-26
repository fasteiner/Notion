BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "Test-NotionApiSettings" {
    AfterEach { Set-NotionTestConnection }

    It "Is true with a connection" {
        Set-NotionTestConnection -Uri "https://api.notion.com/v1" -Token "not-a-real-token"
        InModuleScope Notion { Test-NotionApiSettings } | Should -BeTrue
    }

    It "Is false without one and names the command that needs it" {
        Set-NotionTestConnection
        $result = InModuleScope Notion { Test-NotionApiSettings "Get-NotionPage" -ErrorAction SilentlyContinue }
        $result | Should -BeFalse
        { InModuleScope Notion { Test-NotionApiSettings "Get-NotionPage" -ErrorAction Stop } } | Should -Throw "Get-NotionPage: *Connect-Notion*"
    }
}
