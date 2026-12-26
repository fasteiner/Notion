BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "Get-NotionDatabaseEntry" {
    BeforeAll {
        Start-NotionTestServer
        $page = @{
            object           = "page"
            id               = "11111111-1111-1111-1111-111111111111"
            created_time     = "2024-05-01T10:00:00.000Z"
            last_edited_time = "2024-05-01T10:00:00.000Z"
            parent           = @{ type = "workspace"; workspace = $true }
            properties       = @{ Done = @{ id = "a"; type = "checkbox"; checkbox = $true } }
        }
        $database = @{
            object      = "database"
            id          = "22222222-2222-2222-2222-222222222222"
            parent      = @{ type = "workspace"; workspace = $true }
            properties  = @{ Done = @{ id = "a"; name = "Done"; type = "checkbox"; checkbox = @{} } }
            title       = @()
            description = @()
        }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It "Should query the database and return pages and databases" {
        Add-NotionTestList -Results $page, $database

        $result = Get-NotionDatabaseEntry -DatabaseId "abc"

        $result.ForEach({ $_.GetType().Name }) | Should -Be @("notion_page", "notion_database")
        $result[0].id | Should -Be "11111111-1111-1111-1111-111111111111"
        $result[0].properties["Done"].checkbox | Should -BeTrue
        $request = @(Get-NotionTestRequest)
        $request.Count | Should -Be 1
        $request[0].Method | Should -Be "POST"
        $request[0].Path | Should -BeExactly "/v1/databases/abc/query"
        $request[0].Query | Should -BeNullOrEmpty
        $request[0].Body.PSObject.Properties.Name | Should -Not -Contain "filter"
        $request[0].Body.PSObject.Properties.Name | Should -Not -Contain "sorts"
    }

    It "Should send filter and sorts, the first sort first" {
        Add-NotionTestList -Results $page
        $filter = New-NotionFilter "Done" checkbox equals $false

        $null = Get-NotionDatabaseEntry "abc" -Filter $filter -Sort (New-NotionSort "Due" -Descending), "Name"

        $sent = (Get-NotionTestRequest).Body
        $sent.filter | ConvertTo-Json -Compress | Should -BeExactly '{"property":"Done","checkbox":{"equals":false}}'
        ConvertTo-Json -InputObject $sent.sorts -Compress | Should -BeExactly '[{"property":"Due","direction":"descending"},{"property":"Name","direction":"ascending"}]'
    }

    It "Should send a single sort as a list" {
        Add-NotionTestList -Results $page

        $null = Get-NotionDatabaseEntry "abc" -Sort "Name"

        (Get-NotionTestRequest).Text -replace "\s" | Should -Match '"sorts":\[\{"property":"Name","direction":"ascending"\}\]'
    }

    It "Should take a filter in the format of the API" {
        Add-NotionTestList -Results $page

        $null = Get-NotionDatabaseEntry "abc" -Filter @{ property = "Done"; checkbox = @{ equals = $true } }

        (Get-NotionTestRequest).Body.filter | ConvertTo-Json -Compress | Should -BeExactly '{"property":"Done","checkbox":{"equals":true}}'
    }

    It "Should ask for single properties and encode names and ids" {
        Add-NotionTestList -Results $page

        $null = Get-NotionDatabaseEntry "abc" -Property "title", "Due date", "R&D"

        (Get-NotionTestRequest).Query | Should -BeExactly "?filter_properties=title&filter_properties=Due%20date&filter_properties=R%26D"
    }

    It "Should take ids and databases from the pipeline" {
        Add-NotionTestList -Results $page
        Add-NotionTestList -Results $page

        $null = "abc", [pscustomobject]@{ object = "database"; id = "def" } | Get-NotionDatabaseEntry

        (Get-NotionTestRequest).Path | Should -Be @("/v1/databases/abc/query", "/v1/databases/def/query")
    }

    It "Should send nothing with a wrong filter or number of entries" {
        { Get-NotionDatabaseEntry "abc" -Filter "Done" } | Should -Throw "*New-NotionFilter*"
        { Get-NotionDatabaseEntry "abc" -First 0 } | Should -Throw

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It "Should refuse <Name> as filter instead of returning all entries" -ForEach @(
        @{ Name = "null"; Value = $null }
        @{ Name = "an empty text"; Value = "" }
        @{ Name = "false"; Value = $false }
        @{ Name = "an empty list"; Value = @() }
        @{ Name = "an empty and"; Value = @{ and = @() } }
        @{ Name = "an or with nothing"; Value = @{ or = $null } }
        @{ Name = "a nested empty group"; Value = @{ and = @(@{ or = @() }) } }
    ) {
        { Get-NotionDatabaseEntry "abc" -Filter $Value } | Should -Throw

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It "Should return nothing but the error when Notion refuses the query" {
        Add-NotionTestError -Status 400 -Message "Could not find property"

        $result = Get-NotionDatabaseEntry "abc" -ErrorVariable problem -ErrorAction SilentlyContinue 6>$null

        $result | Should -BeNullOrEmpty
        "$problem" | Should -Match "Could not find property"
    }

    Context "When the paging is left to Invoke-NotionApiCall" {
        It "Should pass on the number of entries" {
            Mock -ModuleName Notion -CommandName Invoke-NotionApiCall -MockWith { }

            $null = Get-NotionDatabaseEntry "abc" -First 250

            Should -Invoke -ModuleName Notion -CommandName Invoke-NotionApiCall -Exactly -Times 1 -ParameterFilter { $First -eq 250 }
        }

        It "Should return nothing when nothing matches" {
            Mock -ModuleName Notion -CommandName Invoke-NotionApiCall -MockWith { }

            Get-NotionDatabaseEntry "abc" | Should -BeNullOrEmpty

            Should -Invoke -ModuleName Notion -CommandName Invoke-NotionApiCall -Exactly -Times 1 -ParameterFilter { -not $First }
        }
    }
}
