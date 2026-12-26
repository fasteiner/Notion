BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Add-NotionDatabaseProperty' {
    BeforeAll {
        Start-NotionTestServer
        $response = @{ object = 'database'; id = 'd1'; parent = @{ type = 'page_id'; page_id = 'p1' }; properties = @{ Name = @{ id = 'title'; name = 'Name'; type = 'title'; title = @{} } } }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        # The command reads the database, then it changes it
        1..2 | ForEach-Object { Add-NotionTestResponse -Body $response }

        function Get-SentChange { @(Get-NotionTestRequest | Where-Object -Property Method -EQ 'PATCH') }
    }

    It 'Should not touch a property that exists (<_>)' -ForEach 'Name', 'title' {
        { Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName $_ -Property (New-NotionCheckboxDatabaseProperty) -ErrorAction Stop } |
            Should -Throw -ErrorId 'PropertyExists,Add-NotionDatabaseProperty'

        Get-SentChange | Should -BeNullOrEmpty
    }

    It 'Should add a property' {
        $database = Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'Price' -Property (New-NotionNumberDatabaseProperty -Format euro)

        $request = Get-SentChange
        $request | Should -HaveCount 1
        $request[0].Method | Should -Be 'PATCH'
        $request[0].Path | Should -Be '/v1/databases/d1'
        $request[0].Text | ConvertFrom-Json | ConvertTo-Json -Depth 9 -Compress | Should -BeExactly '{"properties":{"Price":{"number":{"format":"euro"}}}}'
        $database | Should -BeOfType 'notion_database'
    }

    It 'Should take a hashtable as the definition' {
        $null = Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'Price' -Property @{ type = 'number'; number = @{ format = 'euro' } }

        (Get-SentChange).Body.properties.Price.number.format | Should -Be 'euro'
    }

    It 'Should add all piped properties with one request' {
        $null = [pscustomobject]@{ PropertyName = 'A'; Property = New-NotionCheckboxDatabaseProperty },
        [pscustomobject]@{ PropertyName = 'B'; Property = New-NotionUrlDatabaseProperty } | Add-NotionDatabaseProperty -DatabaseId 'd1'

        $request = Get-SentChange
        $request | Should -HaveCount 1
        $request[0].Body.properties.PSObject.Properties.Name | Sort-Object | Should -Be 'A', 'B'
    }

    It 'Should add the property to all piped databases' {
        $databases = InModuleScope Notion { foreach ($id in 'd1', 'd2') { $database = [notion_database]::new(); $database.id = $id; $database } }
        1..2 | ForEach-Object { Add-NotionTestResponse -Body $response }

        $databases | Add-NotionDatabaseProperty -PropertyName 'A' -Property (New-NotionCheckboxDatabaseProperty) | Should -HaveCount 2

        (Get-SentChange).Path | Should -Be '/v1/databases/d1', '/v1/databases/d2'
    }

    It 'Should send nothing for a definition it cannot use' {
        { Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'A' -Property 5 -ErrorAction Stop } | Should -Throw -ErrorId 'InvalidDatabaseProperty,Add-NotionDatabaseProperty'
        { Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'A' -Property @{ id = 'x'; type = 'not_known_yet' } -ErrorAction Stop } | Should -Throw -ErrorId 'InvalidDatabaseProperty,Add-NotionDatabaseProperty'

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should send nothing with -WhatIf' {
        Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'A' -Property (New-NotionCheckboxDatabaseProperty) -WhatIf | Should -BeNullOrEmpty

        Get-SentChange | Should -BeNullOrEmpty
    }

    It 'Should return nothing when Notion answers with an error' {
        Clear-NotionTestServer
        Add-NotionTestError -Status 404 -Message 'Test error'
        Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'A' -Property (New-NotionCheckboxDatabaseProperty) -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

        Clear-NotionTestServer
        Add-NotionTestResponse -Body $response
        Add-NotionTestError -Status 400 -Message 'Test error'
        Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'A' -Property (New-NotionCheckboxDatabaseProperty) -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}
