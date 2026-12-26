BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Writing data sources' {
    BeforeAll {
        Start-NotionTestServer
        $source = @{
            object     = 'data_source'
            id         = 'ds1'
            title      = @(@{ type = 'text'; text = @{ content = 'Tasks' }; plain_text = 'Tasks' })
            parent     = @{ type = 'database_id'; database_id = 'db1' }
            in_trash   = $false
            properties = @{
                Name  = @{ id = 'title'; name = 'Name'; type = 'title'; title = @{} }
                Price = @{ id = 'p'; name = 'Price'; type = 'number'; number = @{ format = 'euro' } }
            }
        }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    Context 'Restore-NotionDataSource' {
        It 'sends in_trash = $false and nothing else' {
            Add-NotionTestResponse -Body $source

            Restore-NotionDataSource -DataSourceId 'ds1' -Confirm:$false | Should -BeOfType [notion_data_source]

            $request = Get-NotionTestRequest
            $request.Method | Should -Be 'PATCH'
            $request.Path | Should -Be '/v1/data_sources/ds1'
            $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
            $request.Text -replace '\s' | Should -BeExactly "{`"in_trash`":false}"
        }

        It 'takes data sources from the pipeline, and does nothing with -WhatIf' {
            Add-NotionTestResponse -Body $source
            $read = [notion_data_source]::ConvertFromObject($source)
            $read | Restore-NotionDataSource -WhatIf | Should -BeNullOrEmpty
            Get-NotionTestRequest | Should -BeNullOrEmpty
            $null = $read | Restore-NotionDataSource -Confirm:$false
            (Get-NotionTestRequest).Path | Should -Be '/v1/data_sources/ds1'
        }

        It 'returns nothing after an error' {
            Add-NotionTestError -Status 404 -Code 'object_not_found'
            Restore-NotionDataSource 'ds1' -Confirm:$false -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }
    }
}
