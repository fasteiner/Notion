BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Remove-NotionDatabase' {
    BeforeAll {
        Start-NotionTestServer
        $response = @{ object = 'database'; id = 'p1'; in_trash = $true; archived = $true; parent = @{ type = 'page_id'; page_id = 'p0' }; properties = @{} }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        Add-NotionTestResponse -Body $response
    }

    It 'Should send only in_trash and return the database (<_>)' -ForEach 'Remove-NotionDatabase', 'Move-NotionDatabaseToArchive' {
        $database = & $_ -DatabaseId 'p1' -Confirm:$false

        $request = @(Get-NotionTestRequest)
        $request | Should -HaveCount 1
        $request[0].Method | Should -Be 'PATCH'
        $request[0].Path | Should -Be '/v1/databases/p1'
        $request[0].Body | ConvertTo-Json -Compress | Should -Be '{"in_trash":true}'
        $database | Should -BeOfType 'notion_database'
        $database.in_trash | Should -Be $true
    }

    It 'Should take databases and ids from the pipeline' {
        $database = Get-NotionDatabase -DatabaseId 'p1'
        1..2 | ForEach-Object { Add-NotionTestResponse -Body $response }

        $result = $database, 'p2' | Remove-NotionDatabase -Confirm:$false

        $result | Should -HaveCount 2
        (Get-NotionTestRequest | Select-Object -Last 2).Path | Should -Be '/v1/databases/p1', '/v1/databases/p2'
    }

    It 'Should send nothing with -WhatIf' {
        Remove-NotionDatabase -DatabaseId 'p1' -WhatIf | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should return nothing when Notion answers with an error' {
        Clear-NotionTestServer
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find database'

        Remove-NotionDatabase -DatabaseId 'p1' -Confirm:$false -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}
