BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "Resolve-NotionUri" {
    BeforeAll {
        InModuleScope Notion { $script:NotionApiUri = "https://api.notion.com/v1/" }
    }
    AfterAll {
        InModuleScope Notion { $script:NotionApiUri = $null }
    }

    It "Returns <expected> for <uri>" -ForEach @(
        @{ uri = "/users/me"; expected = "https://api.notion.com/v1/users/me" }
        @{ uri = "users/me"; expected = "https://api.notion.com/v1/users/me" }
        @{ uri = "https://api.notion.com/v1"; expected = "https://api.notion.com/v1" }
        @{ uri = "https://api.notion.com/v1/pages/1?a=b"; expected = "https://api.notion.com/v1/pages/1?a=b" }
        @{ uri = "HTTPS://API.notion.com/v1/users"; expected = "HTTPS://API.notion.com/v1/users" }
    ) {
        InModuleScope Notion -Parameters $_ { Resolve-NotionUri -Uri $uri } | Should -BeExactly $expected
    }

    It "Returns nothing for <uri>" -ForEach @(
        @{ uri = "https://example.com/v1/users" }
        @{ uri = "https://api.notion.com/v1.example.com/users" }
        @{ uri = "https://api.notion.com.example.com/v1/users" }
        @{ uri = "https://api.notion.com:8443/v1/users" }
        @{ uri = "https://api.notion.com/v1/../v2/users" }
        @{ uri = "https://api.notion.com@example.com/v1/users" }
        @{ uri = "http://api.notion.com/v1/users" }
        @{ uri = "ftp://api.notion.com/v1/users" }
        @{ uri = "https://" }
    ) {
        InModuleScope Notion -Parameters $_ { Resolve-NotionUri -Uri $uri } | Should -BeNullOrEmpty
    }

    It "Accepts another server with -AnyHost, over https or on this computer" {
        InModuleScope Notion {
            Resolve-NotionUri -Uri "https://example.com/v1/users" -AnyHost | Should -Be "https://example.com/v1/users"
            Resolve-NotionUri -Uri "http://localhost:8080/v1/users" -AnyHost | Should -Be "http://localhost:8080/v1/users"
            Resolve-NotionUri -Uri "http://example.com/v1/users" -AnyHost | Should -BeNullOrEmpty
        }
    }
}
