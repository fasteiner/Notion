BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "Search-Notion" {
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

    It "Should search everything without parameters" {
        Add-NotionTestList -Results $page, $database

        $result = Search-Notion

        $result.ForEach({ $_.GetType().Name }) | Should -Be @("notion_page", "notion_database")
        $request = @(Get-NotionTestRequest)
        $request.Count | Should -Be 1
        $request[0].Method | Should -Be "POST"
        $request[0].Path | Should -BeExactly "/v1/search"
        foreach ($name in "query", "filter", "sort")
        {
            $request[0].Body.PSObject.Properties.Name | Should -Not -Contain $name
        }
    }

    It "Should send the query, also as -Title and from the pipeline" {
        1..3 | ForEach-Object { Add-NotionTestList -Results $page }

        $null = Search-Notion "Notes"
        $null = Search-Notion -Title "Notes"
        $null = "Notes" | Search-Notion

        (Get-NotionTestRequest).Body.query | Should -Be @("Notes", "Notes", "Notes")
    }

    # Without a text everything would be returned, and the next command in the pipeline would change everything
    It "Should refuse <Name> and send nothing" -ForEach @(
        @{ Name = "an empty text"; Query = "" }
        @{ Name = "null"; Query = $null }
        @{ Name = "only spaces"; Query = "  " }
    ) {
        Add-NotionTestList -Results $page

        { Search-Notion -Query $Query } | Should -Throw
        { Search-Notion $Query } | Should -Throw
        { $Query | Search-Notion -ErrorAction Stop } | Should -Throw

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It "Should search only <Type>" -ForEach @(@{ Type = "Page"; Value = "page" }, @{ Type = "Database"; Value = "database" }) {
        Add-NotionTestList -Results $page

        $null = Search-Notion -Type $Type

        $sent = (Get-NotionTestRequest).Body.filter
        $sent.property | Should -BeExactly "object"
        $sent.value | Should -BeExactly $Value
    }

    It "Should sort by the time of the last edit" {
        Add-NotionTestList -Results $page

        $null = Search-Notion -SortDirection Descending

        (Get-NotionTestRequest).Body.sort | ConvertTo-Json -Compress | Should -BeExactly '{"timestamp":"last_edited_time","direction":"descending"}'
    }

    It "Should refuse another type" {
        { Search-Notion -Type "Block" } | Should -Throw

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It "Should return nothing but the error when Notion refuses the search" {
        Add-NotionTestError -Status 400 -Message "body failed validation"

        $result = Search-Notion -ErrorVariable problem -ErrorAction SilentlyContinue 6>$null

        $result | Should -BeNullOrEmpty
        "$problem" | Should -Match "body failed validation"
    }

    Context "When the paging is left to Invoke-NotionApiCall" {
        It "Should pass on the number of results" {
            Mock -ModuleName Notion -CommandName Invoke-NotionApiCall -MockWith { }

            $null = Search-Notion -First 5

            Should -Invoke -ModuleName Notion -CommandName Invoke-NotionApiCall -Exactly -Times 1 -ParameterFilter { $First -eq 5 }
        }

        It "Should return nothing when nothing is found" {
            Mock -ModuleName Notion -CommandName Invoke-NotionApiCall -MockWith { }

            Search-Notion "missing" | Should -BeNullOrEmpty
        }
    }
}
