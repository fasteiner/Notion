BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Data sources' {
    BeforeAll {
        Start-NotionTestServer

        function New-Source([string]$Id, [string]$Title)
        {
            @{
                object     = 'data_source'
                id         = $Id
                title      = @(@{ type = 'text'; text = @{ content = $Title }; plain_text = $Title })
                parent     = @{ type = 'database_id'; database_id = 'db1' }
                properties = @{ Name = @{ id = 'title'; name = 'Name'; type = 'title'; title = @{} } }
            }
        }

        # The database with the version 2025-09-03: no columns, but its data sources
        function New-Database([hashtable[]]$Source = @())
        {
            @{ object = 'database'; id = 'db1'; title = @(); parent = @{ type = 'workspace'; workspace = $true }; data_sources = @($Source) }
        }

        # The answer of Notion with the version 2022-06-28, from the API
        $severalSources = '{"object":"error","status":400,"code":"validation_error","message":"Databases with multiple data sources are not supported in this API version.","additional_data":{"error_type":"multiple_data_sources_for_database","database_id":"db1","child_data_source_ids":["ds1","ds2"],"minimum_api_version":"2025-09-03"},"request_id":"r1"}'
        $page = @{ object = 'page'; id = 'p1'; parent = @{ type = 'data_source_id'; data_source_id = 'ds1'; database_id = 'db1' }; properties = @{} }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    Describe 'Get-NotionDataSource' {
        It 'returns one data source with its columns' {
            Add-NotionTestResponse -Body (New-Source 'ds1' 'Tasks')

            $source = Get-NotionDataSource -DataSourceId 'ds1'

            $source | Should -BeOfType [notion_data_source]
            $source.title.plain_text | Should -Be 'Tasks'
            $source.properties['Name'].type | Should -Be 'title'
            $request = Get-NotionTestRequest
            $request.Method | Should -Be 'GET'
            $request.Path | Should -Be '/v1/data_sources/ds1'
            $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
        }

        It 'returns all data sources of a database, in their order' {
            Add-NotionTestResponse -Body (New-Database @{ id = 'ds1'; name = 'Tasks' }, @{ id = 'ds2'; name = 'Archive' })
            Add-NotionTestResponse -Body (New-Source 'ds1' 'Tasks')
            Add-NotionTestResponse -Body (New-Source 'ds2' 'Archive')

            (Get-NotionDataSource -DatabaseId 'db1').id | Should -Be 'ds1', 'ds2'

            $requests = Get-NotionTestRequest
            $requests.Path | Should -Be '/v1/databases/db1', '/v1/data_sources/ds1', '/v1/data_sources/ds2'
            $requests.ForEach({ $_.Headers['Notion-Version'] }) | Select-Object -Unique | Should -Be '2025-09-03'
        }

        It 'takes <Case> from the pipeline' -ForEach @(
            @{ Case = 'ids of data sources'; Given = { 'ds1' }; Path = '/v1/data_sources/ds1' }
            @{ Case = 'data sources'; Given = { [notion_data_source]::ConvertFromObject((New-Source 'ds1' 'Tasks')) }; Path = '/v1/data_sources/ds1' }
            @{ Case = 'databases'; Given = { [notion_database]::ConvertFromObject((New-Database)) }; Path = '/v1/databases/db1' }
        ) {
            Add-NotionTestResponse -Body ($Path -match 'databases' ? (New-Database @{ id = 'ds1'; name = 'Tasks' }) : (New-Source 'ds1' 'Tasks'))
            Add-NotionTestResponse -Body (New-Source 'ds1' 'Tasks')

            (& $Given | Get-NotionDataSource).id | Should -Be 'ds1'

            @(Get-NotionTestRequest)[0].Path | Should -Be $Path
        }

        It 'says so when no data source of a database can be read' {
            Add-NotionTestResponse -Body (New-Database)

            Get-NotionDataSource -DatabaseId 'db1' -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

            $problem[0].FullyQualifiedErrorId | Should -Be 'NoDataSource,Get-NotionDataSource'
            "$problem" | Should -Match 'db1'
        }

        It 'returns nothing but the error when Notion refuses' {
            Add-NotionTestError -Status 404 -Code 'object_not_found'
            Get-NotionDataSource -DataSourceId 'ds1' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Add-NotionTestError -Status 404 -Code 'object_not_found'
            Get-NotionDataSource -DatabaseId 'db1' -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty
            "$problem" | Should -Not -Match 'NoDataSource'
        }

        It 'does not mistake a data source of the caller for its input' {
            Add-NotionTestResponse -Body (New-Source 'ds1' 'Tasks')

            $global:_ = [notion_data_source]::ConvertFromObject((New-Source 'ds9' 'Other'))
            try { $null = Get-NotionDataSource -DataSourceId 'ds1' }
            finally { Remove-Variable -Name _ -Scope Global }

            (Get-NotionTestRequest).Path | Should -Be '/v1/data_sources/ds1'
        }
    }

    Describe 'New-NotionPage in a data source' {
        It 'sends <Case> as the parent, without the database' -ForEach @(
            @{ Case = 'a data source'; Parent = { [notion_data_source]::ConvertFromObject((New-Source 'ds1' 'Tasks')) } }
            @{ Case = 'New-NotionParent'; Parent = { New-NotionParent -Type data_source_id -Id 'ds1' } }
            @{ Case = 'the parent of a page'; Parent = { [notion_page]::ConvertFromObject($page).parent } }
        ) {
            Add-NotionTestResponse -Body $page

            $result = New-NotionPage -Parent (& $Parent) -Title 'New'

            $result.parent.data_source_id | Should -Be 'ds1'
            $request = Get-NotionTestRequest
            $request.Path | Should -Be '/v1/pages'
            $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
            $request.Body.parent.PSObject.Properties.Name | Sort-Object | Should -Be 'data_source_id', 'type'
            $request.Body.parent.data_source_id | Should -Be 'ds1'
        }
    }
}
