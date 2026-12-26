BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

# No real token and no network: a web server on this machine answers.
Describe "Connect-Notion" {
    BeforeAll {
        Start-NotionTestServer
        $script:url = InModuleScope Notion { $script:NotionApiUri }
        $script:token = ConvertTo-SecureString -String "not-a-real-token" -AsPlainText -Force
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        Set-NotionTestConnection
    }

    Context "When Notion accepts the token" {
        BeforeEach { Add-NotionTestResponse -Body @{ object = "user"; id = "bot-1"; type = "bot" } }

        It "Should return the URL and the default API version, and write nothing to the console" {
            $shown = Connect-Notion -BearerToken $token -ApiUrl "$url/" 6>&1
            @($shown).Count | Should -Be 1
            $shown.url | Should -Be $url
            $shown.version | Should -Be "2022-06-28"
        }

        It "Should accept the old name of the parameter" {
            (Connect-Notion -BearerToken $token -notionURL $url).url | Should -Be $url
        }

        It "Should ask who the token belongs to, with the token and the version given" {
            $null = Connect-Notion -BearerToken $token -ApiUrl $url -APIVersion "2022-02-22"
            $request = Get-NotionTestRequest
            $request.Method | Should -Be "GET"
            $request.Path | Should -Be "/v1/users/me"
            $request.Headers["Authorization"] | Should -Be "Bearer not-a-real-token"
            $request.Headers["Notion-Version"] | Should -Be "2022-02-22"
        }

        It "Should keep the connection for the commands that follow" {
            $null = Connect-Notion -BearerToken $token -ApiUrl $url
            Add-NotionTestResponse -Body @{ object = "page"; id = "p1" }
            (Invoke-NotionApiCall "/pages/p1").id | Should -Be "p1"
        }

        It "Should use the address of Notion when none is given" {
            Mock -ModuleName Notion Invoke-NotionHttpRequest { [pscustomobject]@{ StatusCode = 200; Content = [pscustomobject]@{ object = "user" } } }
            (Connect-Notion -BearerToken $token).url | Should -Be "https://api.notion.com/v1"
        }
    }

    Context "When the connection fails" {
        It "Should say why and keep the connection there was" {
            Set-NotionTestConnection -Uri $url -Token "the-old-token"
            Add-NotionTestError -Status 401 -Code "unauthorized" -Message "API token is invalid."
            $result = Connect-Notion -BearerToken $token -ApiUrl $url -ErrorVariable problem -ErrorAction SilentlyContinue
            $result | Should -BeNullOrEmpty
            $problem[-1].Exception.Message | Should -Match "Failed to connect to Notion API.*API token is invalid\."
            $problem[-1].CategoryInfo.Category | Should -Be "AuthenticationError"
            Add-NotionTestResponse -Body @{ object = "page" }
            $null = Invoke-NotionApiCall "/pages/p1"
            @(Get-NotionTestRequest)[-1].Headers["Authorization"] | Should -Be "Bearer the-old-token"
        }

        It "Should stop the script with -ErrorAction Stop when nobody answers" {
            { Connect-Notion -BearerToken $token -ApiUrl "http://localhost:1/v1" -ErrorAction Stop } |
                Should -Throw "Failed to connect to Notion API*" -ErrorId "NotionConnectionFailed,Connect-Notion"
        }

        It "Should refuse an address without https" {
            { Connect-Notion -BearerToken $token -ApiUrl "http://notion.example.com/v1" -ErrorAction Stop } | Should -Throw "*https*"
        }
    }

    Context "When the input is wrong" {
        It "Should refuse a token that is no secure string: <Value>" -ForEach @(
            @{ Value = 'plain text' }
            @{ Value = '' }
            @{ Value = $null }
        ) {
            { Connect-Notion -BearerToken $Value } | Should -Throw
        }

        It "Should refuse an API version it does not know" {
            { Connect-Notion -BearerToken $token -APIVersion '1999-01-01' } | Should -Throw
        }
    }
}
