BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Remove-NotionDatabaseProperty' {
    BeforeAll {
        Start-NotionTestServer
        $databaseId = '668d797c-76fa-4934-9b05-ad288df2d136'

        function New-DatabaseResponse
        {
            param ([string]$Id = $databaseId)

            # https://developers.notion.com/reference/update-a-database, shortened
            @{
                object     = 'database'
                id         = $Id
                title      = @()
                parent     = @{ type = 'page_id'; page_id = '98ad959b-2b6a-4774-80ee-00246fb0ea9b' }
                properties = @{ Name = @{ id = 'title'; name = 'Name'; type = 'title'; title = @{} } }
            }
        }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should send null for the property and return the database' {
        Add-NotionTestResponse -Body (New-DatabaseResponse)

        $database = Remove-NotionDatabaseProperty -DatabaseId $databaseId -Property 'Old estimate' -Confirm:$false

        $request = @(Get-NotionTestRequest)
        $request | Should -HaveCount 1
        $request[0].Method | Should -Be 'PATCH'
        $request[0].Path | Should -Be "/v1/databases/$databaseId"
        $request[0].Text | ConvertFrom-Json | ConvertTo-Json -Compress | Should -BeExactly '{"properties":{"Old estimate":null}}'
        $database | Should -BeOfType 'notion_database'
        $database.id | Should -Be $databaseId
    }

    It 'Should send nothing with -WhatIf' {
        Remove-NotionDatabaseProperty -DatabaseId $databaseId -Property 'Score' -WhatIf | Should -BeNullOrEmpty
        'A', 'B' | Remove-NotionDatabaseProperty -DatabaseId $databaseId -WhatIf | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should ask before it removes' {
        (Get-Command -Name Remove-NotionDatabaseProperty).ScriptBlock.Attributes.Where({ $_ -is [System.Management.Automation.CmdletBindingAttribute] }).ConfirmImpact |
            Should -Be 'High'
    }

    It 'Should remove all piped names in one request' {
        Add-NotionTestResponse -Body (New-DatabaseResponse)

        $null = 'A', 'B', 'A' | Remove-NotionDatabaseProperty -DatabaseId $databaseId -Confirm:$false

        $request = @(Get-NotionTestRequest)
        $request | Should -HaveCount 1
        $request[0].Body.properties.PSObject.Properties.Name | Sort-Object | Should -Be 'A', 'B'
        $request[0].Body.properties.A | Should -BeNullOrEmpty
    }

    It 'Should take the names as an array' {
        Add-NotionTestResponse -Body (New-DatabaseResponse)

        $null = Remove-NotionDatabaseProperty $databaseId -Property 'A', 'B' -Confirm:$false

        (Get-NotionTestRequest).Body.properties.PSObject.Properties.Name | Sort-Object | Should -Be 'A', 'B'
    }

    It 'Should take piped databases and send one request for each' {
        $databases = InModuleScope Notion {
            foreach ($id in 'd1', 'd2') { $database = [notion_database]::new(); $database.id = $id; $database }
        }
        Add-NotionTestResponse -Body (New-DatabaseResponse -Id 'd1')
        Add-NotionTestResponse -Body (New-DatabaseResponse -Id 'd2')

        $result = $databases | Remove-NotionDatabaseProperty -Property 'Score' -Confirm:$false

        (Get-NotionTestRequest).Path | Should -Be '/v1/databases/d1', '/v1/databases/d2'
        (Get-NotionTestRequest).Text | ForEach-Object { $_ | ConvertFrom-Json | ConvertTo-Json -Compress } |
            Should -Be '{"properties":{"Score":null}}', '{"properties":{"Score":null}}'
        $result.id | Should -Be 'd1', 'd2'
    }

    It 'Should remove a piped property object by its id' {
        $property = InModuleScope Notion {
            $property = [notion_number_database_property]::new(); $property.id = 'pvxY'; $property.name = 'Score'; $property
        }
        Add-NotionTestResponse -Body (New-DatabaseResponse)

        $null = $property | Remove-NotionDatabaseProperty -DatabaseId $databaseId -Confirm:$false

        (Get-NotionTestRequest).Text | ConvertFrom-Json | ConvertTo-Json -Compress | Should -BeExactly '{"properties":{"pvxY":null}}'
    }

    It 'Should remove a property of a data source, <Name>' -ForEach @(
        @{ Name = 'given by its id'; Call = { Remove-NotionDatabaseProperty -DataSourceId 'ds1' -Property 'Score' -Confirm:$false } }
        @{ Name = 'with a piped name'; Call = { 'Score' | Remove-NotionDatabaseProperty -DataSourceId 'ds1' -Confirm:$false } }
        @{ Name = 'piped in'; Call = { [notion_data_source]::ConvertFromObject($source) | Remove-NotionDatabaseProperty -Property 'Score' -Confirm:$false } }
    ) {
        $source = @{ object = 'data_source'; id = 'ds1'; title = @(); properties = @{}; parent = @{ type = 'database_id'; database_id = 'db1' } }
        Add-NotionTestResponse -Body $source

        & $Call | Should -BeOfType 'notion_data_source'

        $request = Get-NotionTestRequest
        $request.Path | Should -Be '/v1/data_sources/ds1'
        $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
        $request.Text | ConvertFrom-Json | ConvertTo-Json -Compress | Should -BeExactly '{"properties":{"Score":null}}'
    }

    It 'Should not mistake a data source of the caller for its input' {
        Add-NotionTestResponse -Body (New-DatabaseResponse)

        $global:_ = [notion_data_source]::ConvertFromObject(@{ object = 'data_source'; id = 'ds9'; title = @(); properties = @{} })
        try { $null = Remove-NotionDatabaseProperty -DatabaseId $databaseId -Property 'Score' -Confirm:$false }
        finally { $global:_ = $null }

        (Get-NotionTestRequest).Path | Should -Be "/v1/databases/$databaseId"
    }

    It 'Should send a relation back with the data source it was read with, <Name>' -ForEach @(
        @{ Name = 'database'; Object = 'database'; Arguments = @{ DatabaseId = 'x1' } }
        @{ Name = 'data source'; Object = 'data_source'; Arguments = @{ DataSourceId = 'x1' } }
    ) {
        Mock -ModuleName Notion Register-NotionReadRelation { $InputObject }
        Add-NotionTestResponse -Body @{ object = $Object; id = 'x1'; title = @(); properties = @{} }

        (Remove-NotionDatabaseProperty @Arguments -Property 'Score' -Confirm:$false).id | Should -Be 'x1'

        Should -Invoke -ModuleName Notion Register-NotionReadRelation -Times 1 -Exactly
    }

    It 'Should refuse what is no property and send nothing' {
        { Get-Date | Remove-NotionDatabaseProperty -DatabaseId $databaseId -Confirm:$false -ErrorAction Stop } |
            Should -Throw -ErrorId 'NotADatabaseProperty,Remove-NotionDatabaseProperty'

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should return nothing when Notion answers with an error' {
        Add-NotionTestError -Status 400 -Message 'Cannot delete title property.'

        $result = Remove-NotionDatabaseProperty -DatabaseId $databaseId -Property 'Name' -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable failure

        $result | Should -BeNullOrEmpty
        "$failure" | Should -Match 'Cannot delete title property'
    }
}
