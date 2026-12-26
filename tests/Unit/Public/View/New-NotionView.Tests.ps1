BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionView' {
    BeforeAll {
        Start-NotionTestServer
        $view = @{ object = 'view'; id = 'v1'; name = 'Open'; type = 'table' }
        $new = @{ DatabaseId = 'd1'; DataSourceId = 's1'; Name = 'Open'; Type = 'table' }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should create a view with what is given and nothing else' {
        Add-NotionTestResponse -Body $view

        $result = New-NotionView @new

        $result | Should -BeOfType 'notion_view'
        $request = Get-NotionTestRequest
        $request.Method | Should -Be 'POST'
        $request.Path | Should -Be '/v1/views'
        $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
        $request.Body.PSObject.Properties.Name | Sort-Object | Should -Be @('data_source_id', 'database_id', 'name', 'type')
        $request.Body.database_id | Should -Be 'd1'
        $request.Body.data_source_id | Should -Be 's1'
    }

    It 'Should take the only data source of the database' {
        Mock -ModuleName Notion -CommandName Resolve-NotionDataSource -MockWith { 's9' }
        Add-NotionTestResponse -Body $view

        $null = New-NotionView -DatabaseId 'd1' -Name 'Open' -Type table

        (Get-NotionTestRequest).Body.data_source_id | Should -Be 's9'
        Should -Invoke -ModuleName Notion -CommandName Resolve-NotionDataSource -Times 1 -Exactly -ParameterFilter { $DatabaseId -eq 'd1' }
    }

    It 'Should create nothing and name the data sources when there are several' {
        Add-NotionTestResponse -Body @{ object = 'database'; id = 'd1'; data_sources = @(@{ id = 's1'; name = 'Tasks' }, @{ id = 's2'; name = 'Projects' }) }
        's1', 's2' | ForEach-Object { Add-NotionTestResponse -Body @{ object = 'data_source'; id = $_; in_trash = $false; properties = @{} } }

        New-NotionView -DatabaseId 'd1' -Name 'Open' -Type table -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

        "$problem" | Should -Match 'Tasks \(s1\), Projects \(s2\).*-DataSourceId'
        @(Get-NotionTestRequest).Method | Should -Not -Contain 'POST'
    }

    It 'Should create nothing without a data source' {
        Mock -ModuleName Notion -CommandName Resolve-NotionDataSource -MockWith { }

        New-NotionView -DatabaseId 'd1' -Name 'Open' -Type table | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should send filter, sorts, quick filters and configuration' {
        Add-NotionTestResponse -Body $view
        $configuration = @{ wrap_cells = $true }

        $null = New-NotionView @new -Filter (New-NotionFilter Done checkbox equals $false) -Sort (New-NotionSort Due -Descending), 'Name' -QuickFilter @{
            Kind  = New-NotionFilter Kind select equals 'A'
            State = @{ status = @{ equals = 'Open' } }
            Score = @{}
        } -Configuration $configuration

        $body = (Get-NotionTestRequest).Body
        $body.filter | ConvertTo-Json -Compress | Should -Be '{"property":"Done","checkbox":{"equals":false}}'
        ConvertTo-Json $body.sorts -Compress | Should -Be '[{"property":"Due","direction":"descending"},{"property":"Name","direction":"ascending"}]'
        $body.quick_filters.Kind | ConvertTo-Json -Compress | Should -Be '{"select":{"equals":"A"}}'
        $body.quick_filters.State | ConvertTo-Json -Compress | Should -Be '{"status":{"equals":"Open"}}'
        $body.quick_filters.Score | ConvertTo-Json -Compress | Should -Be '{}'
        $body.configuration.type | Should -Be 'table'
        $body.configuration.wrap_cells | Should -BeTrue
        $configuration.Keys | Should -Be 'wrap_cells' -Because 'the hashtable belongs to the caller'
    }

    It 'Should copy a view as Get-NotionView returned it' {
        $json = '{"object":"view","id":"v1","filter":{"property":"a","select":{"equals":"A"}},"sorts":[{"property":"b","direction":"ascending"}],"quick_filters":{"c":{"select":{"equals":"A"}},"d":{}},"configuration":{"type":"table","properties":[{"property_id":"title","visible":true}],"wrap_cells":true}}'
        $source = [notion_view]::ConvertFromObject(($json | ConvertFrom-Json))
        Add-NotionTestResponse -Body $view

        $null = New-NotionView @new -Filter $source.filter -Sort $source.sorts -QuickFilter $source.quick_filters -Configuration $source.configuration

        $sent = (Get-NotionTestRequest).Body
        $expected = $json | ConvertFrom-Json
        foreach ($name in 'filter', 'sorts', 'quick_filters')
        {
            ConvertTo-Json $sent.$name -Depth 9 -Compress | Should -BeExactly (ConvertTo-Json $expected.$name -Depth 9 -Compress) -Because $name
        }
        $sent.configuration.wrap_cells | Should -BeTrue
        $sent.configuration.properties[0].property_id | Should -Be 'title'
    }

    It 'Should place the view: <Name>' -ForEach @(
        @{ Name = 'start'; Parameters = @{ Position = 'Start' }; Expected = '{"type":"start"}' }
        @{ Name = 'end'; Parameters = @{ Position = 'End' }; Expected = '{"type":"end"}' }
        @{ Name = 'after another'; Parameters = @{ After = 'v0' }; Expected = '{"type":"after_view","view_id":"v0"}' }
    ) {
        Add-NotionTestResponse -Body $view

        $null = New-NotionView @new @Parameters

        (Get-NotionTestRequest).Body.position | ConvertTo-Json -Compress | Should -Be $Expected
    }

    It 'Should create nothing with <Name>' -ForEach @(
        @{ Name = 'a sort by a timestamp, which Notion would drop'; Parameters = @{ Sort = @{ timestamp = 'created_time' } }; Message = '*created_time*property*' }
        @{ Name = 'an empty filter group'; Parameters = @{ Filter = @{ and = @() } }; Message = '*no filter*' }
        @{ Name = 'an empty filter'; Parameters = @{ Filter = @{} }; Message = '*filter*empty*' }
        @{ Name = 'a filter that is text'; Parameters = @{ Filter = 'Done' }; Message = '*New-NotionFilter*' }
        @{ Name = 'a quick filter that is text'; Parameters = @{ QuickFilter = @{ Kind = 'A' } }; Message = '*Kind*' }
        @{ Name = 'a configuration of another type'; Parameters = @{ Configuration = @{ type = 'board' } }; Message = '*board*table*' }
        @{ Name = 'a quick filter by a timestamp'; Parameters = @{ QuickFilter = @{ x = New-NotionFilter -Timestamp created_time -Operator past_week } }; Message = '*timestamp*' }
        @{ Name = 'an empty hashtable of quick filters'; Parameters = @{ QuickFilter = @{} }; Message = '*quick filter*' }
        @{ Name = 'an empty configuration'; Parameters = @{ Configuration = @{} }; Message = '*configuration*empty*' }
        @{ Name = 'a configuration that is text'; Parameters = @{ Configuration = 'wide' }; Message = '*configuration*' }
        @{ Name = 'position and after'; Parameters = @{ Position = 'Start'; After = 'v0' }; Message = '*together*' }
    ) {
        { New-NotionView @new @Parameters -ErrorAction Stop } | Should -Throw $Message

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should refuse <Name> for a dashboard, which Notion would drop' -ForEach @(
        @{ Name = 'a filter'; Parameters = @{ Filter = @{ property = 'Done'; checkbox = @{ equals = $true } } } }
        @{ Name = 'a sort'; Parameters = @{ Sort = 'Name' } }
        @{ Name = 'a quick filter'; Parameters = @{ QuickFilter = @{ Kind = @{} } } }
        @{ Name = 'a configuration'; Parameters = @{ Configuration = @{ rows = @() } } }
    ) {
        { New-NotionView -DatabaseId 'd1' -DataSourceId 's1' -Name 'x' -Type dashboard @Parameters -ErrorAction Stop } | Should -Throw '*dashboard*'

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should not offer the type custom, whose definition cannot be given' {
        { New-NotionView -DatabaseId 'd1' -DataSourceId 's1' -Name 'x' -Type custom } | Should -Throw
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should refuse null as filter or sort' {
        { New-NotionView @new -Filter $null } | Should -Throw
        { New-NotionView @new -Sort $null } | Should -Throw
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should send nothing with -WhatIf' {
        New-NotionView @new -WhatIf | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should take a database from the pipeline' {
        Add-NotionTestResponse -Body $view
        $database = [notion_database]::new()
        $database.id = 'd7'

        $null = $database | New-NotionView -DataSourceId 's1' -Name 'Open' -Type table

        (Get-NotionTestRequest).Body.database_id | Should -Be 'd7'
    }

    It 'Should return nothing but the error when Notion refuses the view' {
        Add-NotionTestError -Status 400 -Message 'Chart views require a CHART directive'

        New-NotionView @new -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

        "$problem" | Should -Match 'CHART directive'
    }
}
