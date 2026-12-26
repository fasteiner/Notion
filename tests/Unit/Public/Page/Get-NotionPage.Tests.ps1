BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Get-NotionPage' {
    BeforeAll {
        Start-NotionTestServer
        $response = @{ object = 'page'; id = 'p1'; is_locked = $true; parent = @{ type = 'workspace'; workspace = $true }; properties = @{} }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        Add-NotionTestResponse -Body $response
    }

    It 'Should read the page' {
        $page = Get-NotionPage -PageId 'p1'

        (Get-NotionTestRequest).Method | Should -Be 'GET'
        (Get-NotionTestRequest).Path | Should -Be '/v1/pages/p1'
        $page | Should -BeOfType 'notion_page'
        $page.id | Should -Be 'p1'
        $page.is_locked | Should -BeTrue
    }

    It 'Should take ids from the pipeline' {
        Add-NotionTestResponse -Body $response

        'p1', 'p2' | Get-NotionPage | Should -HaveCount 2

        (Get-NotionTestRequest).Path | Should -Be '/v1/pages/p1', '/v1/pages/p2'
    }

    It 'Should return the answer of Notion with -Raw' {
        (Get-NotionPage -PageId 'p1' -Raw).GetType().Name | Should -Be 'PSCustomObject'
    }

    It 'Should return nothing when Notion answers with an error' {
        Clear-NotionTestServer
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find page'

        Get-NotionPage -PageId 'p1' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}
