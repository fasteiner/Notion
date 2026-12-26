BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Update-NotionDatabase' {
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

        $database = Update-NotionDatabase -DatabaseId $databaseId -Title 'Grocery List'

        $request = Get-NotionTestRequest
        $request.Method | Should -Be 'PATCH'
        $request.Path | Should -Be "/v1/databases/$databaseId"
        $request.Body.PSObject.Properties.Name | Should -Be 'title'
        $request.Body.title | Should -HaveCount 1
        $request.Body.title[0].text.content | Should -Be 'Grocery List'
        $database | Should -BeOfType 'notion_database'
    }

    It 'goes on with the next one when a definition cannot be sent: <Case>' -ForEach @(
        @{ Case = 'a relation without a target'; Definition = @{ type = 'relation'; relation = @{ type = 'single_property'; single_property = @{} } } }
        @{ Case = 'a rollup without a relation'; Definition = @{ type = 'rollup'; rollup = @{ function = 'count' } } }
    ) {
        'one', 'two' | Update-NotionDatabase -Title 'New' -Properties @{ Wrong = $Definition } -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

        $own = @($problem | Where-Object FullyQualifiedErrorId -EQ 'InvalidDatabase,Update-NotionDatabase')
        $own.TargetObject | Should -Be 'one', 'two'
        $own[0].Exception.Message | Should -Match 'one was not changed'
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should make a relation to the database that a script put into the raw answer' {
        Add-NotionTestResponse -Body $response
        $raw = '{"type":"relation","relation":{"database_id":"old","data_source_id":"oldsource","type":"single_property","single_property":{}}}' | ConvertFrom-Json
        $raw.relation.database_id = 'new'

        $null = Update-NotionDatabase -DatabaseId $databaseId -Properties @{ Rel = $raw }

        $sent = (Get-NotionTestRequest).Body.properties.Rel.relation
        $sent.database_id | Should -Be 'new'
        $sent.PSObject.Properties.Name | Should -Not -Contain 'data_source_id'
    }

    It 'Should send the description' {
        Add-NotionTestResponse -Body $response

        $null = Update-NotionDatabase -DatabaseId $databaseId -Description 'What to buy'

        (Get-NotionTestRequest).Body.PSObject.Properties.Name | Should -Be 'description'
        (Get-NotionTestRequest).Body.description[0].text.content | Should -Be 'What to buy'
    }

    It 'Should add a property and remove the one set to null' {
        Add-NotionTestResponse -Body $response

        $null = Update-NotionDatabase -DatabaseId $databaseId -Confirm:$false -Properties @{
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

        $null = Update-NotionDatabase -DatabaseId $databaseId -Properties $database.properties -Confirm:$false

        $sent = (Get-NotionTestRequest).Body.properties
        $sent.PSObject.Properties.Name | Sort-Object | Should -Be 'Name', 'Price'
        $sent.Price | Should -BeNullOrEmpty
    }

    It 'Should never remove a property it does not know, and warn' {
        $null = Update-NotionDatabase -DatabaseId $databaseId -Title 'A' -Confirm:$false -WarningVariable warning -WarningAction SilentlyContinue -Properties @{
            Place = @{ id = 'xyz'; type = 'not_known_yet'; not_known_yet = @{} }
        }

        "$warning" | Should -Match 'Place'
        (Get-NotionTestRequest).Text | Should -Not -Match 'Place'
    }

    It 'Should send nothing when a value cannot be used' {
        { Update-NotionDatabase -DatabaseId $databaseId -Title 'A' -Properties @{ X = 5 } -ErrorAction Stop } | Should -Throw -ErrorId 'InvalidDatabase,Update-NotionDatabase'
        { Update-NotionDatabase -DatabaseId $databaseId -Title 'A' -Icon @{ type = 'not_known_yet' } -ErrorAction Stop } | Should -Throw -ErrorId 'InvalidDatabase,Update-NotionDatabase'

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should send <Json> for <Name>' -ForEach @(
        @{ Name = '-Icon $null'; Arguments = @{ Icon = $null }; Json = '{"icon":null}' }
        @{ Name = '-Cover $null'; Arguments = @{ Cover = $null }; Json = '{"cover":null}' }
        @{ Name = 'an emoji'; Arguments = @{ Icon = 'x' }; Json = '{"icon":{"type":"emoji","emoji":"x"}}' }
        @{ Name = '-IsInline $false'; Arguments = @{ IsInline = $false }; Json = '{"is_inline":false}' }
        @{ Name = '-InTrash $false'; Arguments = @{ InTrash = $false }; Json = '{"in_trash":false}' }
        @{ Name = '-InTrash $true'; Arguments = @{ InTrash = $true }; Json = '{"in_trash":true}' }
        @{ Name = 'an empty description'; Arguments = @{ Description = '' }; Json = '{"description":[]}' }
    ) {
        Add-NotionTestResponse -Body $response

        $null = Update-NotionDatabase -DatabaseId $databaseId @Arguments -Confirm:$false -ErrorAction Stop

        (Get-NotionTestRequest).Text | ConvertFrom-Json | ConvertTo-Json -Depth 9 -Compress | Should -Be $Json
    }

    It 'Should send <_> as the title' -ForEach 2026, 0 {
        Add-NotionTestResponse -Body $response

        $null = Update-NotionDatabase -DatabaseId $databaseId -Title $_

        (Get-NotionTestRequest).Body.title[0].text.content | Should -Be "$_"
    }

    It 'Should not clear the title or the description with a variable that is null' {
        Add-NotionTestResponse -Body $response

        $null = Update-NotionDatabase -DatabaseId $databaseId -Title 'New' -Description $null
        (Get-NotionTestRequest).Body.PSObject.Properties.Name | Should -Be 'title'

        Clear-NotionTestServer
        { Update-NotionDatabase -DatabaseId $databaseId -Title $null -Description $null -ErrorAction Stop } | Should -Throw -ErrorId 'NothingToChange,Update-NotionDatabase'
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should pass one answer on for all properties, so that "No to All" counts' {
        Mock -ModuleName Notion Confirm-NotionHighImpact { $Answer.Asked = 1 + $Answer.Asked; $Answer.Asked -gt 2 }

        Update-NotionDatabase -DatabaseId $databaseId -Properties @{ A = $null; B = $null } | Should -BeNullOrEmpty
        Get-NotionTestRequest | Should -BeNullOrEmpty

        # The third question is the first yes, so the count went on from one property to the next
        Add-NotionTestResponse -Body $response
        $null = Update-NotionDatabase -DatabaseId $databaseId -Properties @{ A = $null; B = $null; C = $null }
        @((Get-NotionTestRequest).Body.properties.PSObject.Properties.Name) | Should -HaveCount 1
    }

    It 'Should keep the property when the answer is no, and send the other changes' {
        Add-NotionTestResponse -Body $response
        Mock -ModuleName Notion Confirm-NotionHighImpact { $false }

        $null = Update-NotionDatabase -DatabaseId $databaseId -Title 'A' -Properties @{ Old = $null; Site = @{ type = 'url'; url = @{} } }

        Should -Invoke -ModuleName Notion Confirm-NotionHighImpact -Times 1 -Exactly
        $sent = (Get-NotionTestRequest).Body
        $sent.properties.PSObject.Properties.Name | Should -Be 'Site'
        $sent.title[0].text.content | Should -Be 'A'
    }

    It 'Should send nothing when the answer for <Name> is no' -ForEach @(
        @{ Name = 'the only change'; Arguments = @{ Properties = @{ Old = $null } } }
        @{ Name = 'the trash'; Arguments = @{ InTrash = $true; Title = 'A' } }
    ) {
        Mock -ModuleName Notion Confirm-NotionHighImpact { $false }

        Update-NotionDatabase -DatabaseId $databaseId @Arguments | Should -BeNullOrEmpty

        Should -Invoke -ModuleName Notion Confirm-NotionHighImpact -Times 1 -Exactly
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should take ids from the pipeline' {
        1..2 | ForEach-Object { Add-NotionTestResponse -Body $response }

        'd1', 'd2' | Update-NotionDatabase -Title 'A' | Should -HaveCount 2

        (Get-NotionTestRequest).Path | Should -Be '/v1/databases/d1', '/v1/databases/d2'
    }

    It 'Should still know the old command name' {
        Add-NotionTestResponse -Body $response

        $null = Edit-NotionDatabase -DatabaseId $databaseId -title 'A'

        (Get-NotionTestRequest).Method | Should -Be 'PATCH'
    }

    It 'Should send nothing with -WhatIf' {
        Update-NotionDatabase -DatabaseId $databaseId -Title 'New' -Properties @{ Old = $null } -WhatIf | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should take a piped database' {
        Add-NotionTestResponse -Body $response
        Add-NotionTestResponse -Body $response

        $null = Get-NotionDatabase -DatabaseId $databaseId | Update-NotionDatabase -Title 'New'

        $request = Get-NotionTestRequest | Select-Object -Last 1
        $request.Method | Should -Be 'PATCH'
        $request.Path | Should -Be "/v1/databases/$databaseId"
        $request.Body.PSObject.Properties.Name | Should -Be 'title'
    }

    It 'Should say so when there is nothing to change' {
        { Update-NotionDatabase -DatabaseId $databaseId -ErrorAction Stop } | Should -Throw -ErrorId 'NothingToChange,Update-NotionDatabase'

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should return nothing when Notion answers with an error' {
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find database'

        Update-NotionDatabase -DatabaseId $databaseId -Title 'New' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}

Describe 'The example of Update-NotionDatabase that adds an option' {
    BeforeAll {
        Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1"
        Import-Module "$PSScriptRoot/../../../Helpers/NotionExample.psm1"
        $code = (Get-NotionExample -ProjectPath "$PSScriptRoot/../../../..").Where({ $_.Name -like 'Update-NotionDatabase #*' -and $_.Code -match 'Fruit' }).Code
        Start-NotionTestServer
        $databaseId = 'd1'

        # The answer of Notion for a database with one select property.
        function Add-Database ([string]$PropertyName, [string]$Type = 'select')
        {
            Add-NotionTestResponse -Body @{
                object = 'database'; id = 'd1'; title = @(); description = @()
                parent = @{ type = 'page_id'; page_id = 'p1' }
                properties = @{ $PropertyName = @{ id = 'a'; name = $PropertyName; type = $Type; $Type = @{ options = @(@{ id = 'o1'; name = 'Bread'; color = 'red' }) } } }
            }
        }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should keep the options there are' {
        Add-Database -PropertyName 'Aisle'
        Add-Database -PropertyName 'Aisle'

        $null = & ([scriptblock]::Create($code))

        $request = @(Get-NotionTestRequest)
        $request[1].Method | Should -Be 'PATCH'
        $request[1].Body.properties.Aisle.select.options.name | Should -Be @('Bread', 'Fruit')
    }

    It 'Should change nothing when the property has another name' {
        Add-Database -PropertyName 'aisle'
        Add-Database -PropertyName 'aisle'

        { & ([scriptblock]::Create($code)) } | Should -Throw '*Aisle*'

        @(Get-NotionTestRequest).Method | Should -Be @('GET')
    }

    It 'Should change nothing when the property is of another type' {
        Add-Database -PropertyName 'Aisle' -Type 'multi_select'
        Add-Database -PropertyName 'Aisle' -Type 'multi_select'

        { & ([scriptblock]::Create($code)) } | Should -Throw '*Aisle*'

        @(Get-NotionTestRequest).Method | Should -Be @('GET')
    }

    It 'Should change nothing when the database cannot be read' {
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find database'
        Add-Database -PropertyName 'Aisle'

        { & ([scriptblock]::Create($code)) 6>$null } | Should -Throw '*Could not find database*'

        @(Get-NotionTestRequest).Method | Should -Be @('GET')
    }
}
