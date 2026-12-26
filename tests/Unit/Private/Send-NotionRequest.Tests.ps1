BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "Send-NotionRequest" {
    BeforeAll {
        Start-NotionTestServer
        Mock -ModuleName Notion -CommandName Start-Sleep
        function Send-Request
        {
            param ([string]$Method = "GET")
            InModuleScope Notion -Parameters @{ method = $Method } {
                Send-NotionRequest -Uri "$script:NotionApiUri/users" -Method $method -Headers @{} -WarningAction SilentlyContinue
            }
        }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It "Repeats <method> after HTTP <status>: <repeats>" -ForEach @(
        foreach ($status in 429, 529) { foreach ($method in "GET", "POST", "PATCH") { @{ status = $status; method = $method; repeats = $true } } }
        foreach ($status in 500, 502, 503, 504)
        {
            @{ status = $status; method = "GET"; repeats = $true }
            foreach ($method in "POST", "PATCH", "DELETE") { @{ status = $status; method = $method; repeats = $false } }
        }
        @{ status = 400; method = "GET"; repeats = $false }
        @{ status = 409; method = "GET"; repeats = $false }
    ) {
        Add-NotionTestError -Status $status
        Add-NotionTestResponse -Body @{ object = "user" }
        $answer = Send-Request -Method $method
        $answer.StatusCode | Should -Be ($repeats ? 200 : $status)
        @(Get-NotionTestRequest).Count | Should -Be ($repeats ? 2 : 1)
    }

    It "Waits as long as Notion asks" {
        Add-NotionTestError -Status 429 -Headers @{ "Retry-After" = "7" }
        Add-NotionTestResponse -Body @{ object = "user" }
        $null = Send-Request
        Should -Invoke -ModuleName Notion -CommandName Start-Sleep -Times 1 -Exactly -ParameterFilter { $Seconds -eq 7 }
    }

    It "Waits longer each time and gives up after five retries" {
        1..6 | ForEach-Object { Add-NotionTestError -Status 503 }
        (Send-Request).StatusCode | Should -Be 503
        @(Get-NotionTestRequest).Count | Should -Be 6
        foreach ($wait in 1, 2, 4, 8, 16)
        {
            Should -Invoke -ModuleName Notion -CommandName Start-Sleep -Times 1 -Exactly -ParameterFilter { $Seconds -eq $wait }
        }
    }

    It "Does not repeat when Notion has blocked the integration" {
        Add-NotionTestResponse -Status 429 -Body @{ code = "rate_limited"; additional_data = @{ rate_limit_reason = "public_api_request_blocked" } }
        (Send-Request).StatusCode | Should -Be 429
        @(Get-NotionTestRequest).Count | Should -Be 1
    }
}
