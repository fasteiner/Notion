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

    Describe 'A database with several data sources' {
        It 'is refused by <Command> with the ids and the way out' -ForEach @(
            @{ Command = 'Get-NotionDatabase'; Code = { Get-NotionDatabase 'db1' -ErrorAction Stop } }
            @{ Command = 'Get-NotionDatabaseEntry'; Code = { Get-NotionDatabaseEntry 'db1' -ErrorAction Stop } }
            @{ Command = 'New-NotionPage'; Code = { New-NotionPage -Parent (New-NotionParent database_id 'db1') -Title 'x' -ErrorAction Stop } }
        ) {
            Add-NotionTestResponse -Status 400 -Body $severalSources

            $problem = { & $Code } | Should -Throw -PassThru

            "$problem" | Should -Match 'ds1, ds2'
            "$problem" | Should -Match 'Get-NotionDataSource -DatabaseId'
            $problem.FullyQualifiedErrorId | Should -Match '^Notion\.validation_error'
            $problem.TargetObject.DataSourceIds | Should -Be 'ds1', 'ds2'
        }
    }

    Describe 'Get-NotionDatabaseEntry with a data source' {
        It 'queries the data source with the same filter and sort' {
            Add-NotionTestList -Results $page

            $result = Get-NotionDatabaseEntry -DataSourceId 'ds1' -Filter (New-NotionFilter 'Done' checkbox equals $true) -Sort 'Name' -Property 'title' -First 5

            $result | Should -BeOfType [notion_page]
            $result.parent.data_source_id | Should -Be 'ds1'
            $request = Get-NotionTestRequest
            $request.Method | Should -Be 'POST'
            $request.Path | Should -Be '/v1/data_sources/ds1/query'
            $request.Query | Should -Be '?filter_properties=title'
            $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
            $request.Body.filter.checkbox.equals | Should -BeTrue
            $request.Body.sorts[0].property | Should -Be 'Name'
        }

        It 'asks for all answers of a long list with the same version' {
            Add-NotionTestList -Results $page -NextCursor 'c2'
            Add-NotionTestList -Results $page

            @(Get-NotionDatabaseEntry -DataSourceId 'ds1').Count | Should -Be 2

            (Get-NotionTestRequest).ForEach({ $_.Headers['Notion-Version'] }) | Should -Be '2025-09-03', '2025-09-03'
        }

        It 'takes data sources from the pipeline' {
            Add-NotionTestList -Results $page

            $null = [notion_data_source]::ConvertFromObject((New-Source 'ds1' 'Tasks')) | Get-NotionDatabaseEntry

            (Get-NotionTestRequest).Path | Should -Be '/v1/data_sources/ds1/query'
        }

        It 'does not mistake a data source of the caller for its input' {
            Add-NotionTestList -Results $page

            $global:_ = [notion_data_source]::ConvertFromObject((New-Source 'ds9' 'Other'))
            try { $null = Get-NotionDatabaseEntry -DatabaseId 'db1' }
            finally { $global:_ = $null }

            (Get-NotionTestRequest).Path | Should -Be '/v1/databases/db1/query'
        }

        It 'still queries a database with the old version' {
            Add-NotionTestList -Results $page

            $null = Get-NotionDatabaseEntry 'db1'

            (Get-NotionTestRequest).Path | Should -Be '/v1/databases/db1/query'
            (Get-NotionTestRequest).Headers['Notion-Version'] | Should -Be '2022-06-28'
        }
    }

    Describe 'Move-NotionPage into a database' {
        It 'finds the data source of a database that has one' {
            Add-NotionTestResponse -Body (New-Database @{ id = 'ds1'; name = 'Tasks' })
            Add-NotionTestResponse -Body $page

            (Move-NotionPage -PageId 'p1' -DatabaseId 'db1' -Confirm:$false).id | Should -Be 'p1'

            $request = @(Get-NotionTestRequest)[1]
            $request.Path | Should -Be '/v1/pages/p1/move'
            $request.Body.parent.type | Should -Be 'data_source_id'
            $request.Body.parent.data_source_id | Should -Be 'ds1'
        }

        It 'takes the id of a data source' {
            Add-NotionTestResponse -Body $page

            $null = Move-NotionPage -PageId 'p1' -DataSourceId 'ds2' -Confirm:$false

            (Get-NotionTestRequest).Path | Should -Be '/v1/pages/p1/move'
            (Get-NotionTestRequest).Body.parent.data_source_id | Should -Be 'ds2'
        }

        It 'moves nothing when there are several, and names them' {
            Add-NotionTestResponse -Body (New-Database @{ id = 'ds1'; name = 'Tasks' }, @{ id = 'ds2'; name = 'Archive' })

            Add-NotionTestResponse -Body (New-Source 'ds1' 'Tasks')
            Add-NotionTestResponse -Body (New-Source 'ds2' 'Archive')

            Move-NotionPage -PageId 'p1' -DatabaseId 'db1' -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

            (Get-NotionTestRequest).Method | Select-Object -Unique | Should -Be 'GET'
            $problem[0].FullyQualifiedErrorId | Should -Be 'SeveralDataSources,Move-NotionPage'
            "$problem" | Should -Match 'Tasks \(ds1\), Archive \(ds2\)'
            "$problem" | Should -Match '-DataSourceId'
        }

        It 'moves nothing when there is none, or with -WhatIf' {
            Add-NotionTestResponse -Body (New-Database)
            Move-NotionPage -PageId 'p1' -DatabaseId 'db1' -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty
            $problem[0].FullyQualifiedErrorId | Should -Be 'NoDataSource,Move-NotionPage'
            Move-NotionPage -PageId 'p1' -DataSourceId 'ds2' -WhatIf | Should -BeNullOrEmpty
            (Get-NotionTestRequest).Method | Should -Be 'GET'
        }

        It 'asks for the data source once for several pages' {
            Add-NotionTestResponse -Body (New-Database @{ id = 'ds1'; name = 'Tasks' })
            Add-NotionTestResponse -Body $page
            Add-NotionTestResponse -Body $page

            $null = 'p1', 'p2' | Move-NotionPage -DatabaseId 'db1' -Confirm:$false

            (Get-NotionTestRequest).Path | Should -Be '/v1/databases/db1', '/v1/pages/p1/move', '/v1/pages/p2/move'
        }
    }

    Describe 'A relation column' {
        BeforeAll {
            $relation = '{"id":"a","name":"Rel","type":"relation","relation":{"database_id":"db1","data_source_id":"ds2","type":"single_property","single_property":{}}}'
            function Get-RawAnswer ($Type)
            {
                "{`"object`":`"$Type`",`"id`":`"x`",`"properties`":{`"Rel`":$relation}}" | ConvertFrom-Json
            }
            # As a command reads it
            function Read-Relation ($Type, $Command = "Get-$($Type -eq 'database' ? 'NotionDatabase' : 'NotionDataSource')")
            {
                $script:rawAnswer = Get-RawAnswer $Type
                Mock Invoke-NotionApiCall -ModuleName Notion { $script:rawAnswer }
                $result = switch ($Command)
                {
                    'Get-NotionDatabaseEntry' { Get-NotionDatabaseEntry -DatabaseId 'x' }
                    'Search-Notion' { Search-Notion }
                    'New-NotionDatabase' { New-NotionDatabase -Parent (New-NotionParent -Type page_id -Id 'p') }
                    'Add-NotionDatabaseProperty' { Add-NotionDatabaseProperty -DatabaseId 'x' -PropertyName 'New' -Property (New-NotionCheckboxDatabaseProperty) }
                    'Remove-NotionDatabaseProperty' { Remove-NotionDatabaseProperty -DatabaseId 'x' -Property 'Rel' -Confirm:$false }
                    'New-NotionDataSource' { New-NotionDataSource 'x' -Confirm:$false }
                    { $_ -like 'Update-*' } { & $Command 'x' -Title 'New' }
                    { $_ -like 'Remove-*e' -or $_ -like 'Restore-*' } { & $Command 'x' -Confirm:$false }
                    default { & $Command 'x' }
                }
                $result.properties['Rel']
            }
        }

        It 'keeps its data source and sends it instead of the database: <Command>' -ForEach @(
            'Get', 'New', 'Update', 'Remove', 'Restore' | ForEach-Object {
                @{ Type = 'database'; Command = "$_-NotionDatabase" }
                @{ Type = 'data_source'; Command = "$_-NotionDataSource" }
            }
            'Add-NotionDatabaseProperty', 'Remove-NotionDatabaseProperty' | ForEach-Object { @{ Type = 'database'; Command = $_ } }
            'Get-NotionDatabaseEntry', 'Search-Notion' | ForEach-Object {
                @{ Type = 'database'; Command = $_ }
                @{ Type = 'data_source'; Command = $_ }
            }
        ) {
            $property = Read-Relation $Type $Command
            $property.relation.data_source_id | Should -Be 'ds2'
            $property.relation.database_id | Should -Be 'db1'
            $request = $property.ToRequest().relation
            $request.data_source_id | Should -Be 'ds2'
            $request.ContainsKey('database_id') | Should -BeFalse
        }

        It 'follows the caller after reading: <Case>' -ForEach @(
            @{ Case = 'another database'; Database = 'db9'; Source = 'ds2'; Sent = @{ database_id = 'db9' } }
            @{ Case = 'another data source'; Database = 'db1'; Source = 'ds9'; Sent = @{ data_source_id = 'ds9' } }
            @{ Case = 'both'; Database = 'db9'; Source = 'ds9'; Sent = @{ data_source_id = 'ds9' } }
            @{ Case = 'another data source and no database'; Database = $null; Source = 'ds9'; Sent = @{ data_source_id = 'ds9' } }
            @{ Case = 'no database'; Database = $null; Source = 'ds2'; Sent = @{ data_source_id = 'ds2' } }
            @{ Case = 'no data source'; Database = 'db1'; Source = $null; Sent = @{ database_id = 'db1' } }
        ) {
            $property = Read-Relation 'database'
            $property.relation.database_id = $Database
            $property.relation.data_source_id = $Source
            $request = $property.ToRequest().relation
            $request.Remove('type')
            $request.Remove('single_property')
            $request | ConvertTo-Json -Compress | Should -BeExactly ($Sent | ConvertTo-Json -Compress)
        }

        It 'sends the database, as 1.0 did, when the definition is <Case>' -ForEach @(
            @{ Case = 'a raw answer'; Edit = { $raw = $relation | ConvertFrom-Json; $raw.relation.database_id = 'db9'; $raw } }
            @{ Case = 'a hashtable'; Edit = { $raw = $relation | ConvertFrom-Json -AsHashtable; $raw.relation.database_id = 'db9'; $raw } }
            @{ Case = 'saved from an object of the module'; Edit = {
                    $raw = Read-Relation 'database' | ConvertTo-Json -Depth 9 -EnumsAsStrings | ConvertFrom-Json; $raw.relation.database_id = 'db9'; $raw }
            }
        ) {
            $request = [notion_databaseproperties]::ConvertFromObject(@{ Rel = & $Edit }).ToRequest()['Rel'].relation
            $request.database_id | Should -Be 'db9'
            $request.ContainsKey('data_source_id') | Should -BeFalse
        }

        It 'sends the database when a whole <_> was changed before the conversion' -ForEach 'database', 'data_source' {
            $raw = Get-RawAnswer $_
            $raw.properties.Rel.relation.database_id = 'db9'

            $request = ($raw | ConvertTo-NotionObject).properties.ToRequest()['Rel'].relation

            $request.database_id | Should -Be 'db9'
            $request.ContainsKey('data_source_id') | Should -BeFalse
        }

        It 'sends the data source that was set after converting a raw answer' {
            $property = [DatabasePropertiesBase]::ConvertFromObject(($relation | ConvertFrom-Json))
            $property.relation.data_source_id = 'ds9'
            $property.ToRequest().relation.data_source_id | Should -Be 'ds9'
        }

        It 'can be made with a data source only' {
            $request = [DatabasePropertiesBase]::ConvertFromObject(@{ relation = @{ data_source_id = 'ds2'; type = 'dual_property'; dual_property = @{} } }).ToRequest().relation
            $request.data_source_id | Should -Be 'ds2'
            $request.type | Should -Be 'dual_property'
        }
    }
}
