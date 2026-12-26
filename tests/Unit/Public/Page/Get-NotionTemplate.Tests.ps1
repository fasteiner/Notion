BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Get-NotionTemplate' {
    BeforeAll {
        Start-NotionTestServer
        # https://developers.notion.com/reference/list-data-source-templates
        $templates = @{
            templates = @(
                @{ id = 'a5da15f6-b853-455d-8827-f906fb52db2b'; name = 'Task'; is_default = $true }
                @{ id = '9cc9ba9e-1ec1-4f7b-b9d9-7b4f3b8a1c11'; name = 'Bug'; is_default = $false }
            )
            has_more = $false; next_cursor = $null
        }
        $database = @{ object = 'database'; id = 'db1'; title = @(); parent = @{ type = 'workspace'; workspace = $true }; data_sources = @(@{ id = 'ds1'; name = 'Tasks' }) }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'returns the templates of a data source' {
        Add-NotionTestResponse -Body $templates

        $result = Get-NotionTemplate -DataSourceId 'ds1'

        $result | Should -HaveCount 2
        $result[0] | Should -BeOfType [notion_template]
        $result.name | Should -Be 'Task', 'Bug'
        $result.is_default | Should -Be $true, $false
        $request = Get-NotionTestRequest
        $request.Path | Should -Be '/v1/data_sources/ds1/templates'
        $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
        $request.Query | Should -BeNullOrEmpty
    }

    It 'lets Notion search for a name' {
        Add-NotionTestResponse -Body $templates
        $null = Get-NotionTemplate -DataSourceId 'ds1' -Name 'big task'
        "$((Get-NotionTestRequest).Query)" | Should -Match 'name=big(\+|%20)task'
    }

    It 'returns nothing when there are none' {
        Add-NotionTestResponse -Body '{"templates":[],"has_more":false,"next_cursor":null}'
        Get-NotionTemplate -DataSourceId 'ds1' | Should -BeNullOrEmpty
    }

    It 'takes <Case>' -ForEach @(
        @{ Case = 'the id of a database'; Call = { Get-NotionTemplate -DatabaseId 'db1' }; FromDatabase = $true }
        @{ Case = 'a database from the pipeline'; Call = { [notion_database]::ConvertFromObject($database) | Get-NotionTemplate }; FromDatabase = $true }
        @{ Case = 'a data source from the pipeline'; Call = { [notion_data_source]::ConvertFromObject(@{ object = 'data_source'; id = 'ds1' }) | Get-NotionTemplate }; FromDatabase = $false }
        @{ Case = 'an id from the pipeline'; Call = { 'ds1' | Get-NotionTemplate }; FromDatabase = $false }
    ) {
        if ($FromDatabase) { Add-NotionTestResponse -Body $database }
        Add-NotionTestResponse -Body $templates

        & $Call | Should -HaveCount 2

        $expected = @(if ($FromDatabase) { '/v1/databases/db1' }) + '/v1/data_sources/ds1/templates'
        @(Get-NotionTestRequest).Path | Should -Be $expected
    }

    It 'asks for no templates when the database has several data sources' {
        Add-NotionTestResponse -Body ($database + @{} | ForEach-Object { $_.data_sources = @(@{ id = 'ds1'; name = 'A' }, @{ id = 'ds2'; name = 'B' }); $_ })
        # In case each data source is asked for
        foreach ($id in 'ds1', 'ds2') { Add-NotionTestResponse -Body @{ object = 'data_source'; id = $id; in_trash = $false } }
        Get-NotionTemplate -DatabaseId 'db1' -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty
        $problem[0].FullyQualifiedErrorId | Should -Be 'SeveralDataSources,Get-NotionTemplate'
        @(Get-NotionTestRequest).Path | Should -Not -Contain '/v1/data_sources/ds1/templates'
    }
}
