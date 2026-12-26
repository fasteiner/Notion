BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionDatabase' {
    BeforeAll {
        Start-NotionTestServer
        # https://developers.notion.com/reference/create-a-database, shortened
        $response = @{
            object      = 'database'
            id          = 'bc1211ca-e3f1-4939-ae34-5260b16f627c'
            title       = @(@{ type = 'text'; text = @{ content = 'Grocery List' }; plain_text = 'Grocery List' })
            description = @()
            is_inline   = $false
            parent      = @{ type = 'page_id'; page_id = 'p1' }
            properties  = @{ Name = @{ id = 'title'; name = 'Name'; type = 'title'; title = @{} } }
        }
        $parent = @{ type = 'page_id'; page_id = 'p1' }
        $properties = @{
            Name  = @{ type = 'title'; title = @{} }
            Price = @{ type = 'number'; number = @{ format = 'dollar' } }
        }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        Add-NotionTestResponse -Body $response
    }

    It 'Should create the database in Notion' {
        $database = New-NotionDatabase -Parent $parent -Title 'Grocery List' -Properties $properties

        $request = @(Get-NotionTestRequest)
        $request | Should -HaveCount 1
        $request[0].Method | Should -Be 'POST'
        $request[0].Path | Should -Be '/v1/databases'
        $request[0].Body.PSObject.Properties.Name | Sort-Object | Should -Be 'parent', 'properties', 'title'
        $request[0].Body.parent.page_id | Should -Be 'p1'
        $request[0].Body.title[0].text.content | Should -Be 'Grocery List'
        $request[0].Body.properties.Price.number.format | Should -Be 'dollar'
        $database | Should -BeOfType 'notion_database'
        $database.id | Should -Be 'bc1211ca-e3f1-4939-ae34-5260b16f627c'
    }

    It 'Should send description, icon, cover and is_inline' {
        $null = New-NotionDatabase -Parent $parent -Title 'A' -Properties $properties -Description 'What to buy' -Icon 'x' -Cover 'https://example.com/cover.jpg' -IsInline

        $sent = (Get-NotionTestRequest).Body
        $sent.description[0].text.content | Should -Be 'What to buy'
        $sent.icon | ConvertTo-Json -Compress | Should -Be '{"type":"emoji","emoji":"x"}'
        $sent.cover.external.url | Should -Be 'https://example.com/cover.jpg'
        $sent.is_inline | Should -BeTrue
    }

    It 'Should send the description of a property' {
        $null = New-NotionDatabase -Parent $parent -Properties @{
            Name  = New-NotionDatabaseProperty -Type title
            Price = New-NotionDatabaseProperty -Type number -PropertyDescription 'Net price'
        }

        (Get-NotionTestRequest).Body.properties.Price.description | Should -Be 'Net price'
    }

    It 'Should make a title property when no properties are given' {
        $null = New-NotionDatabase -Parent $parent -Title 'A'

        (Get-NotionTestRequest).Body.properties | ConvertTo-Json -Compress | Should -Be '{"Name":{"title":{}}}'
    }

    It 'Should take a page as the parent, also from the pipeline' {
        $page = InModuleScope Notion { $page = [notion_page]::new(); $page.id = 'p7'; $page }
        Add-NotionTestResponse -Body $response

        $null = New-NotionDatabase -Parent $page -Title 'A'
        $null = $page | New-NotionDatabase -Title 'A'

        (Get-NotionTestRequest).Body.parent.page_id | Should -Be 'p7', 'p7'
    }

    It 'Should send <Name> as the title' -ForEach @(
        @{ Name = 'a number'; Title = 2026; Expected = '2026' }
        @{ Name = 'a rich text without a type'; Title = @{ text = @{ content = 'My Database' } }; Expected = 'My Database' }
    ) {
        $null = New-NotionDatabase -Parent $parent -Title $Title

        (Get-NotionTestRequest).Body.title[0].text.content | Should -Be $Expected
    }

    It 'Should take title and properties by position' {
        $null = New-NotionDatabase $parent 'Grocery List' $properties

        (Get-NotionTestRequest).Body.title[0].text.content | Should -Be 'Grocery List'
        (Get-NotionTestRequest).Body.properties.Price.number.format | Should -Be 'dollar'
    }

    It 'Should still know the old names' {
        $null = Add-NotionDatabaseToParent -parent_obj $parent -title 'A' -properties $properties

        (Get-NotionTestRequest).Path | Should -Be '/v1/databases'
    }

    It 'Should send nothing when <Name> cannot be used' -ForEach @(
        @{ Name = 'the parent'; Arguments = @{ Parent = 'some-id' } }
        @{ Name = 'a property'; Arguments = @{ Properties = @{ X = 5 } } }
        @{ Name = 'a removed property'; Arguments = @{ Properties = @{ X = $null } } }
        @{ Name = 'the title'; Arguments = @{ Title = [pscustomobject]@{ content = 'A' } } }
        @{ Name = 'the icon'; Arguments = @{ Icon = @{ type = 'not_known_yet' } } }
        @{ Name = 'the cover'; Arguments = @{ Cover = @{ type = 'not_known_yet' } } }
    ) {
        $given = @{ Parent = $parent; Title = 'A' }
        foreach ($key in $Arguments.Keys) { $given[$key] = $Arguments[$key] }

        { New-NotionDatabase @given -ErrorAction Stop } | Should -Throw -ErrorId 'InvalidDatabase,New-NotionDatabase'

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should warn about a property it cannot send' {
        $null = New-NotionDatabase -Parent $parent -WarningVariable warning -WarningAction SilentlyContinue -Properties @{
            Name = @{ type = 'title'; title = @{} }; Place = @{ id = 'x'; type = 'not_known_yet'; not_known_yet = @{} }
        }

        "$warning" | Should -Match 'Place'
        (Get-NotionTestRequest).Body.properties.PSObject.Properties.Name | Should -Be 'Name'
    }

    It 'Should send nothing with -WhatIf' {
        New-NotionDatabase -Parent $parent -Title 'A' -WhatIf | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should return nothing when Notion answers with an error' {
        Clear-NotionTestServer
        Add-NotionTestError -Status 400 -Message 'Title is not provided'

        New-NotionDatabase -Parent $parent -Title 'A' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}
