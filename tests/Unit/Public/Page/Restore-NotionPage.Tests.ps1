BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Restore-NotionPage' {
    BeforeAll {
        Start-NotionTestServer
        $response = @{ object = 'page'; id = 'p1'; in_trash = $false; archived = $false; parent = @{ type = 'page_id'; page_id = 'p0' }; properties = @{} }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        Add-NotionTestResponse -Body $response
    }

    It 'Should send only in_trash and return the page (<_>)' -ForEach 'Restore-NotionPage', 'Restore-NotionPage' {
        $page = & $_ -PageId 'p1' -Confirm:$false

        $request = @(Get-NotionTestRequest)
        $request | Should -HaveCount 1
        $request[0].Method | Should -Be 'PATCH'
        $request[0].Path | Should -Be '/v1/pages/p1'
        $request[0].Body | ConvertTo-Json -Compress | Should -Be '{"in_trash":false}'
        $page | Should -BeOfType 'notion_page'
        $page.in_trash | Should -Be $false
    }

    It 'Should take pages and ids from the pipeline' {
        $page = Get-NotionPage -PageId 'p1'
        1..2 | ForEach-Object { Add-NotionTestResponse -Body $response }

        $result = $page, 'p2' | Restore-NotionPage -Confirm:$false

        $result | Should -HaveCount 2
        (Get-NotionTestRequest | Select-Object -Last 2).Path | Should -Be '/v1/pages/p1', '/v1/pages/p2'
    }

    It 'Should send nothing with -WhatIf' {
        Restore-NotionPage -PageId 'p1' -WhatIf | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should return nothing when Notion answers with an error' {
        Clear-NotionTestServer
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find page'

        Restore-NotionPage -PageId 'p1' -Confirm:$false -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}
