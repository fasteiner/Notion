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

            $result = New-NotionDataSource -DatabaseId 'db1' -Confirm:$false -Title 'Tasks' -Icon '🥕' -Properties @{ Name = @{ title = @{} }; Price = @{ number = @{ format = 'euro' } } }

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

            $null = New-NotionDataSource -DatabaseId 'db1' -Confirm:$false

            $sent = Get-Sent
            $sent.Keys | Sort-Object | Should -Be 'parent', 'properties'
            $sent.properties.Keys | Should -Be 'Name'
        }

        It 'finds the data source for a relation to a database' {
            Add-NotionTestResponse -Body @{ object = 'database'; id = 'db7'; data_sources = @(@{ id = 'ds7'; name = 'Other' }) }
            Add-NotionTestResponse -Body $source
            $link = New-NotionRelationDatabaseProperty -DatabaseId 'db7'

            $null = New-NotionDataSource -DatabaseId 'db1' -Confirm:$false -Properties @{ Name = @{ title = @{} }; Link = $link }

            $requests = @(Get-NotionTestRequest)
            $requests.Method | Should -Be 'GET', 'POST'
            $requests[0].Path | Should -Be '/v1/databases/db7'
            $sent = $requests[1].Text | ConvertFrom-Json -AsHashtable
            $sent.properties.Link.relation.data_source_id | Should -Be 'ds7'
            $sent.properties.Link.relation.ContainsKey('database_id') | Should -BeFalse
            $link.relation.database_id | Should -Be 'db7'
        }

        It 'sends nothing when the database of a relation cannot be read' {
            Add-NotionTestError -Status 404 -Code 'object_not_found'
            $link = New-NotionRelationDatabaseProperty -DatabaseId 'db7'

            New-NotionDataSource -DatabaseId 'db1' -Confirm:$false -Properties @{ Name = @{ title = @{} }; Link = $link } -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

            @(Get-NotionTestRequest).Method | Should -Be 'GET'
        }

        It 'takes a database from the pipeline' {
            Add-NotionTestResponse -Body $source
            $database = [notion_database]::ConvertFromObject(@{ object = 'database'; id = 'db1'; parent = @{ type = 'workspace'; workspace = $true } })

            $null = $database | New-NotionDataSource -Title 'Tasks' -Confirm:$false

            (Get-Sent).parent.database_id | Should -Be 'db1'
        }

        It 'sends nothing when <Case>' -ForEach @(
            @{ Case = 'a column is wrong'; Properties = @{ Price = @{ type = 'numbr' } } }
            @{ Case = 'a column has no definition'; Properties = @{ Name = @{ title = @{} }; Price = $null } }
        ) {
            New-NotionDataSource -DatabaseId 'db1' -Confirm:$false -Properties $Properties -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

            Get-NotionTestRequest | Should -BeNullOrEmpty
            $problem[-1].FullyQualifiedErrorId | Should -Be 'InvalidDataSource,New-NotionDataSource'
        }

        It 'asks first, because Notion then refuses the database for the older version for good' {
            $binding = (Get-Command New-NotionDataSource).ScriptBlock.Attributes.Where({ $_ -is [System.Management.Automation.CmdletBindingAttribute] })

            $binding.ConfirmImpact | Should -Be 'High'
        }

        It 'sends nothing with -WhatIf, and returns nothing after an error' {
            New-NotionDataSource -DatabaseId 'db1' -WhatIf | Should -BeNullOrEmpty
            Get-NotionTestRequest | Should -BeNullOrEmpty
            Add-NotionTestError -Status 400
            New-NotionDataSource -DatabaseId 'db1' -Confirm:$false -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }
    }
}
