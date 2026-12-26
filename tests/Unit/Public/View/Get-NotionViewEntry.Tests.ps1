BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Get-NotionViewEntry' {
    BeforeAll {
        Start-NotionTestServer

        # The answer to a new query of a view: the first ids. Only this answer is no list.
        function Add-Query ([string[]]$Id, [string]$NextCursor, [hashtable]$More = @{})
        {
            Add-NotionTestResponse -Body (@{
                    object = 'view_query'; id = 'q1'; view_id = 'v1'; total_count = 9
                    results = @($Id.ForEach({ @{ object = 'page'; id = $_ } })); has_more = [bool]$NextCursor
                    next_cursor = if ($NextCursor) { $NextCursor }
                } + $More)
        }
        function Add-Page ([string]$Id)
        {
            Add-NotionTestResponse -Body @{ object = 'page'; id = $Id; parent = @{ type = 'database_id'; database_id = 'd1' }; properties = @{} }
        }
        function Add-Deleted { Add-NotionTestResponse -Body @{ object = 'view_query'; id = 'q1'; deleted = $true } }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should return the pages in the order of the view and delete the query' {
        Add-Query -Id 'p2', 'p1'
        Add-Page 'p2'
        Add-Page 'p1'
        Add-Deleted

        $entries = Get-NotionViewEntry -ViewId 'v1'

        $entries.id | Should -Be @('p2', 'p1')
        $entries | Should -BeOfType 'notion_page'
        $requests = @(Get-NotionTestRequest)
        $requests.ForEach({ "$($_.Method) $($_.Path)" }) | Should -Be @('POST /v1/views/v1/queries', 'GET /v1/pages/p2', 'GET /v1/pages/p1', 'DELETE /v1/views/v1/queries/q1')
        $requests.ForEach({ $_.Headers['Notion-Version'] }) | Select-Object -Unique | Should -Be '2025-09-03'
    }

    It 'Should read all pages of the result' {
        Add-Query -Id 'p1' -NextCursor 'c1'
        Add-NotionTestList -Results @{ object = 'page'; id = 'p2' } -NextCursor 'c2'
        Add-NotionTestList -Results @{ object = 'page'; id = 'p3' }
        Add-Page 'p1'
        Add-Page 'p2'
        Add-Page 'p3'
        Add-Deleted

        (Get-NotionViewEntry -ViewId 'v1').id | Should -Be @('p1', 'p2', 'p3')

        $next = @(Get-NotionTestRequest).Where({ $_.Path -eq '/v1/views/v1/queries/q1' -and $_.Method -eq 'GET' })
        $next | Should -HaveCount 2
        $next[0].Query | Should -Match 'start_cursor=c1(&|$)'
        $next[1].Query | Should -Match 'start_cursor=c2(&|$)'
    }

    It 'Should know all ids before the first page is returned: Notion drops the query after 15 minutes' {
        Add-Query -Id 'p1' -NextCursor 'c1'
        Add-NotionTestList -Results @{ object = 'page'; id = 'p2' }
        Add-Page 'p1'
        Add-Page 'p2'
        Add-Deleted

        $before = Get-NotionViewEntry -ViewId 'v1' | ForEach-Object { @(Get-NotionTestRequest).Path -contains '/v1/views/v1/queries/q1' }

        $before | Should -Be @($true, $true)
    }

    It 'Should read no more than -First, also over more than one answer' {
        Add-Query -Id 'p1' -NextCursor 'c1'
        Add-NotionTestList -Results @{ object = 'page'; id = 'p2' } -NextCursor 'c2'
        Add-Page 'p1'
        Add-Page 'p2'
        Add-Deleted

        (Get-NotionViewEntry -ViewId 'v1' -First 2).id | Should -Be @('p1', 'p2')

        $requests = @(Get-NotionTestRequest)
        $requests | Should -HaveCount 5
        $requests[0].Body.page_size | Should -Be 2
        $requests[1].Query | Should -Match 'page_size=1(&|$)'
    }

    It 'Should not ask for more when the first answer is enough' {
        Add-Query -Id 'p1' -NextCursor 'c1'
        Add-Page 'p1'
        Add-Deleted

        @(Get-NotionViewEntry -ViewId 'v1' -First 1) | Should -HaveCount 1

        @(Get-NotionTestRequest) | Should -HaveCount 3
    }

    It 'Should warn when Notion does not return everything' {
        Add-Query -Id 'p1' -More @{ request_status = @{ type = 'incomplete'; incomplete_reason = 'query_result_limit_reached' } }
        Add-Page 'p1'
        Add-Deleted

        $null = Get-NotionViewEntry -ViewId 'v1' -WarningVariable warning -WarningAction SilentlyContinue

        "$warning" | Should -Match 'query_result_limit_reached'
        @($warning) | Should -HaveCount 1
    }

    It 'Should return the other entries when one cannot be read, and still delete the query' {
        Add-Query -Id 'p1', 'p2'
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find page'
        Add-Page 'p2'
        Add-Deleted

        $entries = Get-NotionViewEntry -ViewId 'v1' -ErrorVariable problem -ErrorAction SilentlyContinue

        $entries.id | Should -Be 'p2'
        "$problem" | Should -Match 'Could not find page'
        @(Get-NotionTestRequest)[-1].Method | Should -Be 'DELETE'
    }

    It 'Should delete the query when the caller stops early' {
        Add-Query -Id 'p1', 'p2'
        Add-Page 'p1'
        Add-Deleted

        (Get-NotionViewEntry -ViewId 'v1' | Select-Object -First 1).id | Should -Be 'p1'

        @(Get-NotionTestRequest).Method | Should -Be @('POST', 'GET', 'DELETE')
    }

    It 'Should not report that the query could not be deleted' {
        Add-Query -Id 'p1'
        Add-Page 'p1'
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'gone'

        $null = Get-NotionViewEntry -ViewId 'v1' -ErrorVariable problem -ErrorAction SilentlyContinue

        $problem | Should -BeNullOrEmpty
    }

    It 'Should return nothing for a view without entries' {
        Add-Query -Id @()
        Add-Deleted

        Get-NotionViewEntry -ViewId 'v1' | Should -BeNullOrEmpty
    }

    It 'Should return nothing but the error for a view that is not there' {
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find view'

        Get-NotionViewEntry -ViewId 'v1' -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

        "$problem" | Should -Match 'Could not find view'
        @(Get-NotionTestRequest) | Should -HaveCount 1
    }
}
