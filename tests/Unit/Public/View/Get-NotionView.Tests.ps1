BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Get-NotionView' {
    BeforeAll { Start-NotionTestServer }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should read one view with the version that has views' {
        Add-NotionTestResponse -Body @{ object = 'view'; id = 'v1'; name = 'Open'; type = 'table' }

        $view = Get-NotionView -ViewId 'v1'

        $view | Should -BeOfType 'notion_view'
        $view.name | Should -Be 'Open'
        $request = Get-NotionTestRequest
        $request.Method | Should -Be 'GET'
        $request.Path | Should -Be '/v1/views/v1'
        $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
    }

    It 'Should list the views of <Name> and read each one' -ForEach @(
        @{ Name = 'a database'; Parameters = @{ DatabaseId = 'd1' }; Query = '?database_id=d1' }
        @{ Name = 'a data source'; Parameters = @{ DataSourceId = 's1' }; Query = '?data_source_id=s1' }
    ) {
        Add-NotionTestList -Results @{ object = 'view'; id = 'v1' }, @{ object = 'view'; id = 'v2' }
        Add-NotionTestResponse -Body @{ object = 'view'; id = 'v1'; name = 'One' }
        Add-NotionTestResponse -Body @{ object = 'view'; id = 'v2'; name = 'Two' }

        $views = Get-NotionView @Parameters

        $views.name | Should -Be @('One', 'Two')
        $requests = @(Get-NotionTestRequest)
        $requests.Path | Should -Be @('/v1/views', '/v1/views/v1', '/v1/views/v2')
        $requests[0].Query | Should -Be $Query
        $requests.ForEach({ $_.Headers['Notion-Version'] }) | Select-Object -Unique | Should -Be '2025-09-03'
    }

    It 'Should list no more than -First' {
        Add-NotionTestList -Results @{ object = 'view'; id = 'v1' } -NextCursor 'more'
        Add-NotionTestResponse -Body @{ object = 'view'; id = 'v1'; name = 'One' }

        @(Get-NotionView -DatabaseId 'd1' -First 1) | Should -HaveCount 1

        @(Get-NotionTestRequest) | Should -HaveCount 2
        (Get-NotionTestRequest)[0].Query | Should -Match 'page_size=1(&|$)'
    }

    It 'Should tell a view, an id, a database and a data source from the pipeline apart' {
        $view = [notion_view]::ConvertFromObject([pscustomobject]@{ object = 'view'; id = 'v1' })
        $database = [notion_database]::new()
        $database.id = 'd1'
        $source = [notion_data_source]::new()
        $source.id = 's1'
        Add-NotionTestResponse -Body @{ object = 'view'; id = 'v1' }
        Add-NotionTestResponse -Body @{ object = 'view'; id = 'v2' }
        Add-NotionTestList -Results @{ object = 'view'; id = 'v3' }
        Add-NotionTestResponse -Body @{ object = 'view'; id = 'v3' }
        Add-NotionTestList

        $null = $view, 'v2', $database, $source | Get-NotionView

        $requests = @(Get-NotionTestRequest)
        $requests.Path | Should -Be @('/v1/views/v1', '/v1/views/v2', '/v1/views', '/v1/views/v3', '/v1/views')
        $requests[2].Query | Should -Be '?database_id=d1'
        $requests[4].Query | Should -Be '?data_source_id=s1'
    }

    It 'Should return nothing for a list without views' {
        Add-NotionTestList

        Get-NotionView -DatabaseId 'd1' | Should -BeNullOrEmpty
    }

    It 'Should return the other views when one cannot be read' {
        Add-NotionTestList -Results @{ object = 'view'; id = 'v1' }, @{ object = 'view'; id = 'v2' }
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find view'
        Add-NotionTestResponse -Body @{ object = 'view'; id = 'v2' }

        $views = Get-NotionView -DatabaseId 'd1' -ErrorVariable problem -ErrorAction SilentlyContinue

        $views.id | Should -Be 'v2'
        "$problem" | Should -Match 'Could not find view'
    }

    It 'Should refuse an empty id' {
        { Get-NotionView -ViewId '' } | Should -Throw
        { Get-NotionView -DatabaseId $null } | Should -Throw
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }
}
