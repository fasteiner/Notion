BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Edit-NotionDatabase' {
    BeforeAll {
        Start-NotionTestServer
        $databaseId = '668d797c-76fa-4934-9b05-ad288df2d136'
        # https://developers.notion.com/reference/update-a-database, shortened
        $response = @{
            object     = 'database'
            id         = $databaseId
            title      = @(@{ type = 'text'; text = @{ content = 'Grocery List' }; plain_text = 'Grocery List' })
            parent     = @{ type = 'page_id'; page_id = '98ad959b-2b6a-4774-80ee-00246fb0ea9b' }
            properties = @{
                Name  = @{ id = 'title'; name = 'Name'; type = 'title'; title = @{} }
                Price = @{ id = 'evWq'; name = 'Price'; type = 'number'; number = @{ format = 'dollar' } }
            }
        }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should send only the title when only the title is given' {
        Add-NotionTestResponse -Body $response

        $database = Edit-NotionDatabase -DatabaseId $databaseId -Title 'Grocery List'

        $request = Get-NotionTestRequest
        $request.Method | Should -Be 'PATCH'
        $request.Path | Should -Be "/v1/databases/$databaseId"
        $request.Body.PSObject.Properties.Name | Should -Be 'title'
        $request.Body.title | Should -HaveCount 1
        $request.Body.title[0].text.content | Should -Be 'Grocery List'
        $database | Should -BeOfType 'notion_database'
    }

    It 'Should send the description' {
        Add-NotionTestResponse -Body $response

        $null = Edit-NotionDatabase -DatabaseId $databaseId -Description 'What to buy'

        (Get-NotionTestRequest).Body.PSObject.Properties.Name | Should -Be 'description'
        (Get-NotionTestRequest).Body.description[0].text.content | Should -Be 'What to buy'
    }

    It 'Should add a property and remove the one set to null' {
        Add-NotionTestResponse -Body $response

        $null = Edit-NotionDatabase -DatabaseId $databaseId -Confirm:$false -Properties @{
            Price = @{ type = 'number'; number = @{ format = 'dollar' } }
            Old   = $null
        }

        $sent = (Get-NotionTestRequest).Body.properties
        $sent.PSObject.Properties.Name | Sort-Object | Should -Be 'Old', 'Price'
        $sent.Old | Should -BeNullOrEmpty
        $sent.Price.number.format | Should -Be 'dollar'
    }

    It 'Should remove a property that was set to null in the properties of a database' {
        Add-NotionTestResponse -Body $response
        $database = Get-NotionDatabase -DatabaseId $databaseId
        $database.properties.Price = $null
        Clear-NotionTestServer
        Add-NotionTestResponse -Body $response

        $null = Edit-NotionDatabase -DatabaseId $databaseId -Properties $database.properties -Confirm:$false

        $sent = (Get-NotionTestRequest).Body.properties
        $sent.PSObject.Properties.Name | Sort-Object | Should -Be 'Name', 'Price'
        $sent.Price | Should -BeNullOrEmpty
    }

    It 'Should never remove a property it cannot convert' {
        Edit-NotionDatabase -DatabaseId $databaseId -Confirm:$false -WarningVariable warnings -Properties @{
            Place = @{ id = 'xyz'; type = 'not_known_yet'; not_known_yet = @{} }
        } 3>$null | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
        $warnings | Should -Match 'Place'
    }

    It 'Should send the other properties and name the one it cannot' {
        Add-NotionTestResponse -Body $response

        $null = Edit-NotionDatabase -DatabaseId $databaseId -Confirm:$false -Properties @{
            Place = @{ id = 'xyz'; type = 'not_known_yet'; not_known_yet = @{} }
            Price = @{ type = 'number'; number = @{ format = 'euro' } }
        } 3>$null

        (Get-NotionTestRequest).Text | ConvertFrom-Json | ConvertTo-Json -Depth 5 -Compress |
            Should -BeExactly '{"properties":{"Price":{"number":{"format":"euro"}}}}'
    }

    It 'Should change nothing when a value set into properties that were read is wrong' {
        $properties = [notion_databaseproperties]::ConvertFromObject(@{ Old = @{ id = 'a'; type = 'date'; date = @{} } })
        $properties['New'] = @{ type = 'numbr' }
        $properties['Old'] = $null

        Edit-NotionDatabase -DatabaseId $databaseId -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable errors -Properties $properties |
            Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
        $errors[-1].FullyQualifiedErrorId | Should -Be 'InvalidDatabaseProperty,Edit-NotionDatabase'
    }

    It 'Should keep the options of a column it renames' {
        Add-NotionTestResponse -Body $response

        $null = Edit-NotionDatabase -DatabaseId $databaseId -Properties @{ Priority = @{ type = 'select'; name = 'Prio' } }

        $sent = (Get-NotionTestRequest).Text | ConvertFrom-Json -AsHashtable
        $sent.properties.Priority.name | Should -Be 'Prio'
        $sent.properties.Priority.select.ContainsKey('options') | Should -BeFalse
    }

    It 'Should change nothing when a property is wrong' {
        { Edit-NotionDatabase -DatabaseId $databaseId -ErrorAction Stop -Properties @{ Price = @{ type = 'number' } } } |
            Should -Throw -ErrorId 'InvalidDatabaseProperty,Edit-NotionDatabase'

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should send nothing with -WhatIf' {
        Edit-NotionDatabase -DatabaseId $databaseId -Title 'New' -Properties @{ Old = $null } -WhatIf | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should take a piped database' {
        Add-NotionTestResponse -Body $response
        Add-NotionTestResponse -Body $response

        $null = Get-NotionDatabase -DatabaseId $databaseId | Edit-NotionDatabase -Title 'New'

        $request = Get-NotionTestRequest | Select-Object -Last 1
        $request.Method | Should -Be 'PATCH'
        $request.Path | Should -Be "/v1/databases/$databaseId"
        $request.Body.PSObject.Properties.Name | Should -Be 'title'
    }

    It 'Should say so when there is nothing to change' {
        { Edit-NotionDatabase -DatabaseId $databaseId -ErrorAction Stop } | Should -Throw -ErrorId 'NothingToChange,Edit-NotionDatabase'

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should return nothing when Notion answers with an error' {
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find database'

        Edit-NotionDatabase -DatabaseId $databaseId -Title 'New' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}
