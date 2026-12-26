BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Get-NotionDatabase' {
    BeforeAll { Start-NotionTestServer }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        Add-NotionTestResponse -Body @{ object = 'database'; id = 'd1'; title = @(); parent = @{ type = 'page_id'; page_id = 'p1' }; properties = @{} }
    }

    It 'Should read the database' {
        $database = Get-NotionDatabase -DatabaseId 'd1'

        (Get-NotionTestRequest).Method | Should -Be 'GET'
        (Get-NotionTestRequest).Path | Should -Be '/v1/databases/d1'
        $database | Should -BeOfType 'notion_database'
        $database.id | Should -Be 'd1'
    }

    It 'Should take databases and ids from the pipeline' {
        $database = Get-NotionDatabase 'd1'
        1..2 | ForEach-Object { Add-NotionTestResponse -Body @{ object = 'database'; id = 'x'; parent = @{ type = 'page_id'; page_id = 'p1' } } }

        $database, 'd2' | Get-NotionDatabase | Should -HaveCount 2

        (Get-NotionTestRequest | Select-Object -Last 2).Path | Should -Be '/v1/databases/d1', '/v1/databases/d2'
    }

    It 'Should return nothing when Notion answers with an error' {
        Clear-NotionTestServer
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find database'

        Get-NotionDatabase -DatabaseId 'd1' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}
