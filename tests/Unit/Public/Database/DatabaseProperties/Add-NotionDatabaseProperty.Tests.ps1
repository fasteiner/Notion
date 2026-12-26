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

    It 'Should not overwrite a property of the same or another type' -ForEach 'select', 'checkbox' {
        Clear-NotionTestServer
        Add-NotionTestResponse -Body @{ object = 'database'; id = 'd1'; properties = @{ Category = @{ id = 'abc'; name = 'Category'; type = 'select'; select = @{ options = @(@{ id = '1'; name = 'A'; color = 'red' }) } } } }

        Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'Category' -Property (New-NotionDatabaseProperty -Type $_) -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

        Get-SentChange | Should -BeNullOrEmpty
    }

    It 'Should neither overwrite nor lose a property named <_>, like a member of a hashtable' -ForEach 'Keys', 'Count', 'Values' {
        Clear-NotionTestServer
        Add-NotionTestResponse -Body ('{"object":"database","id":"d1","properties":{"' + $_ + '":{"id":"a1","name":"' + $_ + '","type":"rich_text","rich_text":{}}}}')
        { Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName $_ -Property (New-NotionCheckboxDatabaseProperty) -ErrorAction Stop } |
            Should -Throw -ErrorId 'PropertyExists,Add-NotionDatabaseProperty'
        Get-SentChange | Should -BeNullOrEmpty

        Clear-NotionTestServer
        1..2 | ForEach-Object { Add-NotionTestResponse -Body $response }
        $null = Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName $_ -Property (New-NotionCheckboxDatabaseProperty)
        (Get-SentChange).Text | Should -Match "`"$_`""
    }

    It 'Should not overwrite <_> when the columns arrive as a hashtable' -ForEach 'C1', 'c1', 'Category', 'O]lA' {
        # That is how a database arrives whose names differ only by case
        Mock -ModuleName Notion Invoke-NotionApiCall -ParameterFilter { $method -eq 'GET' } {
            $columns = [hashtable]::new([System.StringComparer]::Ordinal)
            $columns['C1'] = [pscustomobject]@{ id = 'a1'; name = 'C1'; type = 'rich_text'; rich_text = @{} }
            $columns['c1'] = [pscustomobject]@{ id = 'a2'; name = 'c1'; type = 'rich_text'; rich_text = @{} }
            $columns['Category'] = [pscustomobject]@{ id = 'O%5DlA'; name = 'Category'; type = 'rich_text'; rich_text = @{} }
            [pscustomobject]@{ object = 'database'; id = 'd1'; properties = $columns }
        }
        Mock -ModuleName Notion Invoke-NotionApiCall -ParameterFilter { $method -eq 'PATCH' } { }

        { Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName $_ -Property (New-NotionCheckboxDatabaseProperty) -ErrorAction Stop } |
            Should -Throw -ErrorId 'PropertyExists,Add-NotionDatabaseProperty'

        Should -Invoke -ModuleName Notion Invoke-NotionApiCall -Times 0 -Exactly -ParameterFilter { $method -eq 'PATCH' }
    }

    It 'Should send nothing when the properties of the database cannot be read' {
        Clear-NotionTestServer
        Add-NotionTestResponse -Body '{"object":"database","id":"d1","properties":{"Name":{"id":"title","type":"title","title":{}},"NAME":{"id":"abc","type":"url","url":{}}}}'

        Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'NAME' -Property (New-NotionCheckboxDatabaseProperty) -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

        Get-SentChange | Should -BeNullOrEmpty
    }

    It 'Should not add <Name>' -ForEach @(
        @{ Name = 'a name that differs only by case, the module could not read the database any more'; Given = 'CATEGORY' }
        @{ Name = 'the id of a property'; Given = 'O%5DlA' }
        @{ Name = 'the id of a property without its encoding'; Given = 'O]lA' }
    ) {
        Clear-NotionTestServer
        1..2 | ForEach-Object {
            Add-NotionTestResponse -Body @{ object = 'database'; id = 'd1'; properties = @{ Category = @{ id = 'O%5DlA'; name = 'Category'; type = 'rich_text'; rich_text = @{} } } }
        }

        { Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName $Given -Property (New-NotionCheckboxDatabaseProperty) -ErrorAction Stop } |
            Should -Throw -ErrorId 'PropertyExists,Add-NotionDatabaseProperty'

        Get-SentChange | Should -BeNullOrEmpty
    }

    It 'Should not add two names that differ only by case' {
        [pscustomobject]@{ PropertyName = 'A'; Property = New-NotionCheckboxDatabaseProperty }, [pscustomobject]@{ PropertyName = 'a'; Property = New-NotionUrlDatabaseProperty } |
            Add-NotionDatabaseProperty -DatabaseId 'd1' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

        Get-SentChange | Should -BeNullOrEmpty
    }

    It 'Should send nothing at all when <Name>' -ForEach @(
        @{ Name = 'one definition cannot be used'; Second = @{ PropertyName = 'B'; Property = 5 } }
        @{ Name = 'a name is given twice'; Second = @{ PropertyName = 'A'; Property = @{ type = 'url'; url = @{} } } }
    ) {
        $result = [pscustomobject]@{ PropertyName = 'A'; Property = New-NotionCheckboxDatabaseProperty }, [pscustomobject]$Second |
            Add-NotionDatabaseProperty -DatabaseId 'd1' -ErrorAction SilentlyContinue

        $result | Should -BeNullOrEmpty
        Get-SentChange | Should -BeNullOrEmpty
    }

    It 'Should copy a property of another database without its name and ids' {
        $source = InModuleScope Notion {
            [notion_databaseproperties]::ConvertFromObject(('{"Kind":{"id":"abc","name":"Kind","type":"select","select":{"options":[{"id":"1","name":"A","color":"red"}]}},
                "Tasks":{"id":"def","name":"Tasks","type":"relation","relation":{"database_id":"d9","type":"dual_property","dual_property":{"synced_property_id":"x","synced_property_name":"y"}}}}' | ConvertFrom-Json))
        }

        $null = [pscustomobject]@{ PropertyName = 'Copy'; Property = $source['Kind'] }, [pscustomobject]@{ PropertyName = 'Work'; Property = $source['Tasks'] } |
            Add-NotionDatabaseProperty -DatabaseId 'd1'

        $sent = (Get-SentChange).Body.properties
        $sent.Copy.PSObject.Properties.Name | Should -Be 'select'
        $sent.Copy.select.options[0].PSObject.Properties.Name | Sort-Object | Should -Be 'color', 'name'
        $sent.Work.relation.database_id | Should -Be 'd9'
        $sent.Work.relation.dual_property | ConvertTo-Json -Compress | Should -Be '{}'
        $source['Kind'].name | Should -Be 'Kind'
        $source['Kind'].select.options[0].id | Should -Be '1'
    }

    It 'Should send the description of the property, given <Name>' -ForEach @(
        @{ Name = 'as a parameter'; Definition = { New-NotionNumberDatabaseProperty }; Arguments = @{ PropertyDescription = 'Net price' }; Expected = 'Net price' }
        @{ Name = 'in the definition'; Definition = { New-NotionDatabaseProperty -Type number -PropertyDescription 'Net price' }; Arguments = @{}; Expected = 'Net price' }
        @{ Name = 'in both, the parameter counts'; Definition = { New-NotionDatabaseProperty -Type number -PropertyDescription 'Old' }; Arguments = @{ PropertyDescription = 'New' }; Expected = 'New' }
        @{ Name = 'as null, the definition counts'; Definition = { New-NotionDatabaseProperty -Type number -PropertyDescription 'Old' }; Arguments = @{ PropertyDescription = $null }; Expected = 'Old' }
    ) {
        $property = & $Definition
        $before = $property.description

        $null = Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'Price' -Property $property @Arguments

        (Get-SentChange).Body.properties.Price.description | Should -Be $Expected
        $property.description | Should -Be $before
    }

    It 'Should take the description of piped objects, and not that of a piped database' {
        $null = [pscustomobject]@{ PropertyName = 'A'; Property = New-NotionCheckboxDatabaseProperty; PropertyDescription = 'About A' } | Add-NotionDatabaseProperty -DatabaseId 'd1'
        (Get-SentChange).Body.properties.A.description | Should -Be 'About A'

        Clear-NotionTestServer
        1..2 | ForEach-Object { Add-NotionTestResponse -Body $response }
        $database = InModuleScope Notion { $database = [notion_database]::new(); $database.id = 'd1'; $database.description = [rich_text_text]::new('About the database'); $database }
        $null = $database | Add-NotionDatabaseProperty -PropertyName 'A' -Property (New-NotionCheckboxDatabaseProperty)
        (Get-SentChange).Body.properties.A.PSObject.Properties.Name | Should -Be 'checkbox'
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

    Context 'A status property of another database' {
        BeforeAll {
            # Options A to C in the groups given, as Notion returns the property
            function Get-StatusProperty
            {
                param ([string[]]$Group)
                $options = 'A', 'B', 'C' | ForEach-Object { @{ id = "o$_"; name = $_; color = 'red'; description = "About $_" } }
                $number = 0
                $groups = foreach ($name in $Group) { @{ id = "g$number"; name = $name; color = 'gray'; option_ids = @("o$('ABC'[$number++])") } }
                $json = @{ id = 'x'; name = 'Status'; description = 'Where it is'; type = 'status'; status = @{ options = $options; groups = @($groups) } } | ConvertTo-Json -Depth 9
                InModuleScope Notion -Parameters @{ Json = $json } { [DatabasePropertiesBase]::ConvertFromObject(($Json | ConvertFrom-Json)) }
            }
            function Get-SentStatus { ((Get-SentChange).Text | ConvertFrom-Json).properties.Copy }
        }

        It 'Should keep the groups, the descriptions and send no ids' {
            $null = Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'Copy' -Property (Get-StatusProperty -Group 'To-do', 'In progress', 'Complete') -WarningVariable warning

            $sent = Get-SentStatus
            $sent.status.options.name | Should -Be 'A', 'B', 'C'
            $sent.status.options.group | Should -Be 'To-do', 'In progress', 'Complete'
            $sent.status.options[0].description | Should -Be 'About A'
            $sent.status.options.ForEach({ $_.PSObject.Properties.Name }) | Should -Not -Contain 'id'
            $sent.description | Should -Be 'Where it is'
            $warning | Should -BeNullOrEmpty
        }

        It 'Should warn about a group with a name of its own, which Notion does not take' {
            $null = Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'Copy' -Property (Get-StatusProperty -Group 'To-do', 'Doing', 'Complete') -WarningVariable warning -WarningAction SilentlyContinue

            $sent = Get-SentStatus
            $sent.status.options[0].group | Should -Be 'To-do'
            $sent.status.options[1].PSObject.Properties.Name | Should -Not -Contain 'group'
            $sent.status.options[2].group | Should -Be 'Complete'
            "$warning" | Should -Match 'B.*Doing'
            "$warning" | Should -Match 'Copy'
        }
    }

    It 'Should send the description of a property' {
        $null = Add-NotionDatabaseProperty -DatabaseId 'd1' -PropertyName 'Price' -Property @{ type = 'number'; number = @{ format = 'euro' }; description = 'Net' }

        ((Get-SentChange).Text | ConvertFrom-Json).properties.Price.description | Should -Be 'Net'
    }
}
