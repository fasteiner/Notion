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

    Context 'New-NotionDataSource' {
        It 'adds a data source to a database' {
            Add-NotionTestResponse -Body $source

            $result = New-NotionDataSource -DatabaseId 'db1' -Title 'Tasks' -Icon '🥕' -Properties @{ Name = @{ title = @{} }; Price = @{ number = @{ format = 'euro' } } }

            $result | Should -BeOfType [notion_data_source]
            $request = Get-NotionTestRequest
            $request.Method | Should -Be 'POST'
            $request.Path | Should -Be '/v1/data_sources'
            $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
            $sent = Get-Sent
            $sent.parent.Count | Should -Be 2
            $sent.parent.type | Should -Be 'database_id'
            $sent.parent.database_id | Should -Be 'db1'
            $sent.title[0].text.content | Should -Be 'Tasks'
            $sent.icon.emoji | Should -Be '🥕'
            $sent.properties.Name.ContainsKey('title') | Should -BeTrue
            $sent.properties.Price.number.format | Should -Be 'euro'
        }

        It 'has a title column "Name" when no columns are given, and sends nothing that was not given' {
            Add-NotionTestResponse -Body $source

            $null = New-NotionDataSource -DatabaseId 'db1'

            $sent = Get-Sent
            $sent.Keys | Sort-Object | Should -Be 'parent', 'properties'
            $sent.properties.Keys | Should -Be 'Name'
        }

        It 'takes a database from the pipeline' {
            Add-NotionTestResponse -Body $source
            $database = [notion_database]::ConvertFromObject(@{ object = 'database'; id = 'db1'; parent = @{ type = 'workspace'; workspace = $true } })

            $null = $database | New-NotionDataSource -Title 'Tasks'

            (Get-Sent).parent.database_id | Should -Be 'db1'
        }

        It 'sends nothing when <Case>' -ForEach @(
            @{ Case = 'a column is wrong'; Properties = @{ Price = @{ type = 'numbr' } } }
            @{ Case = 'a column has no definition'; Properties = @{ Name = @{ title = @{} }; Price = $null } }
        ) {
            New-NotionDataSource -DatabaseId 'db1' -Properties $Properties -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

            Get-NotionTestRequest | Should -BeNullOrEmpty
            $problem[0].FullyQualifiedErrorId | Should -Be 'InvalidDataSource,New-NotionDataSource'
        }

        It 'sends nothing with -WhatIf, and returns nothing after an error' {
            New-NotionDataSource -DatabaseId 'db1' -WhatIf | Should -BeNullOrEmpty
            Get-NotionTestRequest | Should -BeNullOrEmpty
            Add-NotionTestError -Status 400
            New-NotionDataSource -DatabaseId 'db1' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }
    }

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

        It 'removes a column that is null, and keeps an unknown one' {
            Add-NotionTestResponse -Body $source

            $null = Update-NotionDataSource 'ds1' -Confirm:$false -WarningVariable warnings -Properties @{
                Price = $null
                New   = @{ id = 'x'; type = 'new_type'; new_type = @{} }
            } 3>$null

            $sent = Get-Sent
            $sent.properties.Keys | Should -Be 'Price'
            $sent.properties.Price | Should -BeNullOrEmpty
            "$warnings" | Should -Match 'New'
        }

        It 'removes nothing with -WhatIf' {
            Update-NotionDataSource 'ds1' -Properties @{ Price = $null } -WhatIf | Should -BeNullOrEmpty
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

            $problem[0].FullyQualifiedErrorId | Should -Be "$Id,Update-NotionDataSource"
            Get-NotionTestRequest | Should -BeNullOrEmpty
        }
    }

    Context '<Command>' -ForEach @(
        @{ Command = 'Remove-NotionDataSource'; InTrash = $true }
        @{ Command = 'Restore-NotionDataSource'; InTrash = $false }
    ) {
        It 'sends in_trash = <InTrash> and nothing else' {
            Add-NotionTestResponse -Body $source

            & $Command -DataSourceId 'ds1' -Confirm:$false | Should -BeOfType [notion_data_source]

            $request = Get-NotionTestRequest
            $request.Method | Should -Be 'PATCH'
            $request.Path | Should -Be '/v1/data_sources/ds1'
            $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
            $request.Text -replace '\s' | Should -BeExactly "{`"in_trash`":$("$InTrash".ToLower())}"
        }

        It 'takes data sources from the pipeline, and does nothing with -WhatIf' {
            Add-NotionTestResponse -Body $source
            $read = [notion_data_source]::ConvertFromObject($source)
            $read | & $Command -WhatIf | Should -BeNullOrEmpty
            Get-NotionTestRequest | Should -BeNullOrEmpty
            $null = $read | & $Command -Confirm:$false
            (Get-NotionTestRequest).Path | Should -Be '/v1/data_sources/ds1'
        }

        It 'returns nothing after an error' {
            Add-NotionTestError -Status 404 -Code 'object_not_found'
            & $Command 'ds1' -Confirm:$false -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }
    }
}
