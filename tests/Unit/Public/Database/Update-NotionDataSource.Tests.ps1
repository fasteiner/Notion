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
        function Get-Sent { (Get-NotionTestRequest).Text | ConvertFrom-Json -AsHashtable }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    Context 'Update-NotionDataSource' {
        It 'sends only what was given: <Case>' -ForEach @(
            @{ Case = 'title'; Parameters = @{ Title = 'New' }; Json = '{"title":[{"text":{"content":"New"}}]}' }
            @{ Case = 'an empty title'; Parameters = @{ Title = '' }; Json = '{"title":[]}' }
            @{ Case = 'no icon'; Parameters = @{ Icon = $null }; Json = '{"icon":null}' }
            @{ Case = 'a renamed column'; Parameters = @{ Properties = @{ Price = @{ name = 'Cost' } } }; Json = '{"properties":{"Price":{"name":"Cost"}}}' }
        ) {
            Add-NotionTestResponse -Body $source

            Update-NotionDataSource -DataSourceId 'ds1' @Parameters | Should -BeOfType [notion_data_source]

            $request = Get-NotionTestRequest
            $request.Method | Should -Be 'PATCH'
            $request.Path | Should -Be '/v1/data_sources/ds1'
            $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
            $sent = Get-Sent
            if ($sent.title) { $sent.title = @(@{ text = @{ content = $sent.title[0].text.content } }) }
            $sent | ConvertTo-Json -Depth 9 -Compress | Should -BeExactly $Json
        }

        It 'goes on with the next one when a definition cannot be sent: <Case>' -ForEach @(
            @{ Case = 'a relation without a target'; Definition = @{ type = 'relation'; relation = @{ type = 'single_property'; single_property = @{} } } }
            @{ Case = 'a rollup without a relation'; Definition = @{ type = 'rollup'; rollup = @{ function = 'count' } } }
        ) {
            'one', 'two' | Update-NotionDataSource -Title 'New' -Properties @{ Wrong = $Definition } -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

            $own = @($problem | Where-Object FullyQualifiedErrorId -EQ 'InvalidDataSource,Update-NotionDataSource')
            $own.TargetObject | Should -Be 'one', 'two'
            $own[0].Exception.Message | Should -Match 'one was not changed'
            Get-NotionTestRequest | Should -BeNullOrEmpty
        }

        It 'keeps an unknown column, and warns' {
            Add-NotionTestResponse -Body $source

            $null = Update-NotionDataSource 'ds1' -Confirm:$false -WarningVariable warnings -Properties @{
                Price = @{ name = 'Cost' }
                New   = @{ id = 'x'; type = 'new_type'; new_type = @{} }
            } 3>$null

            $sent = Get-Sent
            $sent.properties.Keys | Should -Be 'Price'
            "$warnings" | Should -Match 'New'
        }

        It 'refuses a column that is null, and sends nothing' {
            'ds1', 'ds2' | Update-NotionDataSource -Title 'New' -Properties @{ Price = $null } -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

            $problem.FullyQualifiedErrorId | Should -Be 'PropertyIsNull,Update-NotionDataSource', 'PropertyIsNull,Update-NotionDataSource'
            "$($problem[0])" | Should -Match 'data source ds1 was not changed.*: Price\..*Remove-NotionDatabaseProperty'
            Get-NotionTestRequest | Should -BeNullOrEmpty
        }

        It 'finds the data source for a relation to a database' {
            Add-NotionTestResponse -Body @{ object = 'database'; id = 'db7'; data_sources = @(@{ id = 'ds7'; name = 'Other' }) }
            Add-NotionTestResponse -Body $source
            $link = New-NotionRelationDatabaseProperty -DatabaseId 'db7'

            $null = Update-NotionDataSource 'ds1' -Properties @{ Link = $link }

            $requests = @(Get-NotionTestRequest)
            $requests.Method | Should -Be 'GET', 'PATCH'
            $requests[0].Path | Should -Be '/v1/databases/db7'
            $sent = $requests[1].Text | ConvertFrom-Json -AsHashtable
            $sent.properties.Link.relation.data_source_id | Should -Be 'ds7'
            $sent.properties.Link.relation.ContainsKey('database_id') | Should -BeFalse
            $link.relation.database_id | Should -Be 'db7'
        }

        It 'sends nothing when the database of a relation cannot be read' {
            Add-NotionTestError -Status 404 -Code 'object_not_found'
            $link = New-NotionRelationDatabaseProperty -DatabaseId 'db7'

            Update-NotionDataSource 'ds1' -Properties @{ Link = $link } -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

            @(Get-NotionTestRequest).Method | Should -Be 'GET'
        }

        It 'removes and changes nothing with -WhatIf' {
            Update-NotionDataSource 'ds1' -Title 'New' -WhatIf | Should -BeNullOrEmpty
            Update-NotionDataSource 'ds1' -Properties @{ Price = @{ name = 'Cost' } } -WhatIf | Should -BeNullOrEmpty
            Update-NotionDataSource 'ds1' -InTrash $true -WhatIf | Should -BeNullOrEmpty
            Get-NotionTestRequest | Should -BeNullOrEmpty
        }

        It 'takes a changed data source from the pipeline' {
            Add-NotionTestResponse -Body $source
            $read = [notion_data_source]::ConvertFromObject($source)

            $null = $read | Update-NotionDataSource -Title 'New'

            (Get-NotionTestRequest).Path | Should -Be '/v1/data_sources/ds1'
        }

        It 'says so when <Case>' -ForEach @(
            @{ Case = 'there is nothing to change'; Parameters = @{}; Id = 'NothingToChange' }
            @{ Case = 'a column is wrong'; Parameters = @{ Title = 'New'; Properties = @{ Price = @{ type = 'numbr' } } }; Id = 'InvalidDataSource' }
        ) {
            Update-NotionDataSource 'ds1' @Parameters -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

            $problem[-1].FullyQualifiedErrorId | Should -Be "$Id,Update-NotionDataSource"
            Get-NotionTestRequest | Should -BeNullOrEmpty
        }
    }
}
