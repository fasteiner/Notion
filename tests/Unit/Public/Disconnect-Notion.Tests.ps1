BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "Disconnect-Notion" {
    BeforeEach { Set-NotionTestConnection -Uri "https://api.notion.com/v1" -Token "not-a-real-token" }
    AfterAll { Set-NotionTestConnection }

    It "Forgets the connection and writes nothing to the console" {
        Disconnect-Notion -Confirm:$false 6>&1 | Should -BeNullOrEmpty
        InModuleScope Notion { "$script:NotionAPIKey$script:NotionApiUri$script:NotionAPIVersion" } | Should -BeNullOrEmpty
        { Invoke-NotionApiCall "/users" -ErrorAction Stop } | Should -Throw -ErrorId "APIKeyNotSet,Invoke-NotionApiCall"
    }

    It "Keeps the connection with -WhatIf" {
        Disconnect-Notion -WhatIf
        InModuleScope Notion { $script:NotionApiUri } | Should -Be "https://api.notion.com/v1"
    }

    It "Works without a connection" {
        Set-NotionTestConnection
        { Disconnect-Notion -Confirm:$false -ErrorAction Stop } | Should -Not -Throw
    }
}
