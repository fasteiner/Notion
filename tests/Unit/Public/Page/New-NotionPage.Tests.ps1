BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionPage' {
    BeforeAll {
        Start-NotionTestServer
        # https://developers.notion.com/reference/post-page, shortened
        $response = @{
            object     = 'page'
            id         = '59833787-2cf9-4fdf-8782-e53db20768a5'
            parent     = @{ type = 'page_id'; page_id = 'p1' }
            properties = @{ title = @{ id = 'title'; type = 'title'; title = @(@{ type = 'text'; text = @{ content = 'Tuscan kale' }; plain_text = 'Tuscan kale' }) } }
        }
        $parent = @{ type = 'page_id'; page_id = 'p1' }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        Add-NotionTestResponse -Body $response
    }

    It 'Should create a page with a title below a page' {
        $page = New-NotionPage -Parent $parent -Title 'Tuscan kale'

        $request = @(Get-NotionTestRequest)
        $request | Should -HaveCount 1
        $request[0].Method | Should -Be 'POST'
        $request[0].Path | Should -Be '/v1/pages'
        $request[0].Body.PSObject.Properties.Name | Sort-Object | Should -Be 'parent', 'properties'
        $request[0].Body.parent.page_id | Should -Be 'p1'
        $request[0].Body.properties.title.title[0].text.content | Should -Be 'Tuscan kale'
        $page | Should -BeOfType 'notion_page'
        $page.id | Should -Be '59833787-2cf9-4fdf-8782-e53db20768a5'
    }

    It 'Should take <Kind> as the parent' -ForEach @(
        @{ Kind = 'a page'; Type = 'notion_page'; Field = 'page_id' }
        @{ Kind = 'a database'; Type = 'notion_database'; Field = 'database_id' }
    ) {
        $object = InModuleScope Notion -Parameters @{ Type = $Type } { $object = New-Object -TypeName $Type; $object.id = 'x1'; $object }

        $null = New-NotionPage -Parent $object -Title 'A'
        Add-NotionTestResponse -Body $response
        $null = $object | New-NotionPage -Title 'A'

        $request = @(Get-NotionTestRequest)
        $request | Should -HaveCount 2
        $request.Body.parent.type | Should -Be $Field, $Field
        $request.Body.parent.$Field | Should -Be 'x1', 'x1'
    }

    It 'Should still know the old names' {
        $null = New-NotionPage -parent_obj $parent -title 'A'
        Add-NotionTestResponse -Body $response
        $null = Add-NotionPageToDatabase -parent_database @{ type = 'database_id'; database_id = 'd1' } -title 'A'

        (Get-NotionTestRequest).Body.parent.type | Should -Be 'page_id', 'database_id'
    }

    It 'Should send the properties of a database entry' {
        $null = New-NotionPage -Parent @{ type = 'database_id'; database_id = 'd1' } -Title 'New' -Properties @{
            Name  = @{ type = 'title'; title = @(@{ type = 'text'; text = @{ content = 'Old' } }) }
            Price = @{ type = 'number'; number = 5 }
            Done  = @{ type = 'checkbox'; checkbox = $false }
        }

        $sent = (Get-NotionTestRequest).Body.properties
        $sent.Price.number | Should -Be 5
        $sent.Done.checkbox | Should -BeFalse
        # -Title replaces the title property, whatever it is called. Its id is always "title".
        $sent.PSObject.Properties.Name | Sort-Object | Should -Be 'Done', 'Price', 'title'
        $sent.title.title[0].text.content | Should -Be 'New'
    }

    It 'Should copy the properties of a page and leave that page as it was' {
        $source = InModuleScope Notion {
            [notion_page]::ConvertFromObject([pscustomobject]@{ object = 'page'; id = 'p9'; properties = [pscustomobject]@{
                        Name  = @{ id = 'title'; type = 'title'; title = @(@{ type = 'text'; text = @{ content = 'Old' }; plain_text = 'Old' }) }
                        Price = @{ id = 'BJXS'; type = 'number'; number = 2.5 }
                        Made  = @{ id = 'xx'; type = 'created_time'; created_time = '2022-03-01T19:05:00.000Z' }
                        Place = @{ id = 'yy'; type = 'not_known_yet'; not_known_yet = @{} }
                    } })
        }

        $null = New-NotionPage -Parent @{ type = 'database_id'; database_id = 'd1' } -Properties $source.properties -Title 'New' -WarningVariable warning -WarningAction SilentlyContinue

        $sent = (Get-NotionTestRequest).Body.properties
        $sent.PSObject.Properties.Name | Sort-Object | Should -Be 'Price', 'title'
        "$warning" | Should -Match 'Place'
        $source.properties['Name'].title[0].plain_text | Should -Be 'Old'
        $source.properties.ContainsKey('title') | Should -BeFalse
    }

    It 'Should return the page when the rest of the blocks fails' {
        $children = 1..101 | ForEach-Object { New-NotionDividerBlock }
        Add-NotionTestError -Status 400 -Message 'Test error'
        $pages = [System.Collections.Generic.List[object]]::new()

        { New-NotionPage -Parent $parent -Title 'A' -Children $children -ErrorAction Stop | ForEach-Object { $pages.Add($_) } } | Should -Throw

        $pages.id | Should -Be '59833787-2cf9-4fdf-8782-e53db20768a5'
    }

    It 'Should replace the title of the properties with an empty one' {
        $null = New-NotionPage -Parent $parent -Title '' -Properties @{ title = @{ type = 'title'; title = @(@{ type = 'text'; text = @{ content = 'Old' } }) } }

        (Get-NotionTestRequest).Text | ConvertFrom-Json | Select-Object -ExpandProperty properties | ConvertTo-Json -Depth 9 -Compress | Should -Be '{"title":{"title":[]}}'
    }

    It 'Should send nothing for an icon that the module does not know' {
        $icon = [pscustomobject]@{ type = 'unsupported'; raw = @{} }
        InModuleScope Notion -Parameters @{ Parent = $parent; Icon = $icon } {
            { New-NotionPage -Parent $Parent -Title 'A' -Icon $Icon -ErrorAction Stop 2>$null } | Should -Throw
        }

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should leave out other properties below a page and warn' {
        $null = New-NotionPage -Parent $parent -Title 'A' -Properties @{ Price = @{ type = 'number'; number = 5 } } -WarningVariable warning -WarningAction SilentlyContinue

        "$warning" | Should -Match 'Price'
        (Get-NotionTestRequest).Body.properties.PSObject.Properties.Name | Should -Be 'title'
    }

    It 'Should send icon and cover' {
        $null = New-NotionPage -Parent $parent -Title 'A' -Icon '🥬' -Cover 'https://example.com/cover.jpg'

        $sent = (Get-NotionTestRequest).Body
        $sent.icon.type | Should -Be 'emoji'
        $sent.icon.emoji | Should -Be '🥬'
        $sent.cover | ConvertTo-Json -Compress | ConvertFrom-Json -AsHashtable | ForEach-Object { $_.Keys | Sort-Object } | Should -Be 'external', 'type'
        $sent.cover.external.url | Should -Be 'https://example.com/cover.jpg'
    }

    It 'Should send at most 100 blocks with the page and the rest after it' {
        $children = 1..120 | ForEach-Object { New-NotionParagraphBlock -RichText "$_" }
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'b101'; type = 'divider'; divider = @{} })

        $null = New-NotionPage -Parent $parent -Title 'A' -Children $children

        $request = @(Get-NotionTestRequest)
        $request | Should -HaveCount 2
        $request[0].Body.children | Should -HaveCount 100
        $request[1].Method | Should -Be 'PATCH'
        $request[1].Path | Should -Be '/v1/blocks/59833787-2cf9-4fdf-8782-e53db20768a5/children'
        $request[1].Body.children | Should -HaveCount 20
        $request[1].Body.children[0].paragraph.rich_text[0].text.content | Should -Be '101'
    }

    It 'Should add the rows of a long table after the page' {
        $table = New-NotionTableBlock -TableData @(1..250 | ForEach-Object { , @("$_") })
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'd1'; type = 'divider'; divider = @{} }, @{ object = 'block'; id = 't1'; type = 'table'; table = @{ table_width = 1 } })
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'r101'; type = 'table_row'; table_row = @{ cells = @() } })
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'r201'; type = 'table_row'; table_row = @{ cells = @() } })

        $page = New-NotionPage -Parent $parent -Title 'A' -Children (New-NotionDividerBlock), $table

        $page.id | Should -Be '59833787-2cf9-4fdf-8782-e53db20768a5'
        $request = @(Get-NotionTestRequest)
        $request.Method | Should -Be 'POST', 'GET', 'PATCH', 'PATCH'
        $request[0].Body.children[1].table.children | Should -HaveCount 100
        $request[1].Path | Should -BeLike '/v1/blocks/59833787-2cf9-4fdf-8782-e53db20768a5/children*'
        $request[2].Path | Should -Be '/v1/blocks/t1/children'
        $request[2].Body.children[0].table_row.cells[0][0].text.content | Should -Be '101'
        $request[3].Body.children | Should -HaveCount 50
    }

    It 'Should add the rows of a long table without notifications, too' {
        $table = New-NotionTableBlock -TableData @(1..101 | ForEach-Object { , @("$_") })
        Add-NotionTestList -Results @(@{ object = 'block'; id = 't1'; type = 'table'; table = @{ table_width = 1 } })
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'r101'; type = 'table_row'; table_row = @{ cells = @() } })

        $null = New-NotionPage -Parent $parent -Title 'A' -Children $table -Silent

        $request = @(Get-NotionTestRequest)
        $request.Method | Should -Be 'POST', 'GET', 'PATCH'
        $request[2].Body.notifications.mode | Should -Be 'silent'
    }

    It 'Should add blocks below the second level after the page' {
        $inner = New-NotionToggleBlock -RichText '3'
        $inner.addChild((New-NotionParagraphBlock -RichText '4'))
        foreach ($level in 2, 1)
        {
            $outer = New-NotionToggleBlock -RichText "$level"
            $outer.addChild($inner)
            $inner = $outer
        }
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'l1'; type = 'toggle'; toggle = @{ rich_text = @() } })
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'l2'; type = 'toggle'; toggle = @{ rich_text = @() } })
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'l3'; type = 'toggle'; toggle = @{ rich_text = @() } })
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'l4'; type = 'paragraph'; paragraph = @{ rich_text = @() } })

        $null = New-NotionPage -Parent $parent -Title 'A' -Children $inner

        $request = @(Get-NotionTestRequest)
        $request.Method | Should -Be 'POST', 'GET', 'GET', 'GET', 'PATCH'
        $request[4].Path | Should -Be '/v1/blocks/l3/children'
    }

    It 'Should return the page and say what is missing when the rows of a table fail' {
        $table = New-NotionTableBlock -TableData @(1..101 | ForEach-Object { , @("$_") })
        Add-NotionTestList -Results @(@{ object = 'block'; id = 't1'; type = 'table'; table = @{ table_width = 1 } })
        Add-NotionTestError -Status 400 -Message 'Test error'

        $page = New-NotionPage -Parent $parent -Title 'A' -Children $table -ErrorAction SilentlyContinue -ErrorVariable problem

        $page.id | Should -Be '59833787-2cf9-4fdf-8782-e53db20768a5'
        "$problem" | Should -BeLike '*at least 1 block(s) inside the block t1 are missing*'
    }

    It 'Should not say that nothing was added when the blocks of the page cannot be read' {
        $table = New-NotionTableBlock -TableData @(1..101 | ForEach-Object { , @("$_") })
        Add-NotionTestError -Status 400 -Message 'Test error'

        $page = New-NotionPage -Parent $parent -Title 'A' -Children $table -ErrorAction SilentlyContinue -ErrorVariable problem

        $page.id | Should -Be '59833787-2cf9-4fdf-8782-e53db20768a5'
        "$problem" | Should -BeLike '*first 1 of 1 blocks were added*could not be read*'
    }

    It 'Should name a block that is left out once' {
        $children = @(1..101 | ForEach-Object { New-NotionDividerBlock }) + [notion_child_page_block]::new('x')
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'b101'; type = 'divider'; divider = @{} })
        $null = New-NotionPage -Parent $parent -Title 'A' -Children (@([notion_child_page_block]::new('y')) + $children) -WarningVariable warning -WarningAction SilentlyContinue
        $warning | Should -HaveCount 1
        "$warning" | Should -BeLike '2 block(s) left out*'
    }

    It 'Should send nothing when <Name> cannot be used' -ForEach @(
        @{ Name = 'the parent'; Arguments = @{ Parent = 'some-id' } }
        @{ Name = 'a property'; Arguments = @{ Properties = @{ X = 5 } } }
        @{ Name = 'the icon'; Arguments = @{ Icon = @{ type = 'not_known_yet' } } }
        @{ Name = 'the cover'; Arguments = @{ Cover = @{ type = 'not_known_yet' } } }
    ) {
        $given = @{ Parent = @{ type = 'database_id'; database_id = 'd1' }; Title = 'A' }
        foreach ($key in $Arguments.Keys) { $given[$key] = $Arguments[$key] }

        $page = New-NotionPage @given -ErrorAction SilentlyContinue -ErrorVariable failure 2>$null

        $page | Should -BeNullOrEmpty
        $failure.FullyQualifiedErrorId | Should -Contain 'InvalidPage,New-NotionPage'
        Get-NotionTestRequest | Should -BeNullOrEmpty
        { New-NotionPage @given -ErrorAction Stop } | Should -Throw
    }

    It 'Should send the template and its time zone' {
        $null = New-NotionPage -Parent $parent -Title 'A' -Template 'a5da15f6-b853-455d-8827-f906fb52db2b' -TemplateTimeZone 'Europe/Vienna'

        $sent = (Get-NotionTestRequest).Body
        $sent.template.type | Should -Be 'template_id'
        $sent.template.template_id | Should -Be 'a5da15f6-b853-455d-8827-f906fb52db2b'
        $sent.template.timezone | Should -Be 'Europe/Vienna'
        $sent.PSObject.Properties.Name | Should -Not -Contain 'children'
    }

    It 'Should send nothing for <Case>' -ForEach @(
        @{ Case = 'a template together with blocks'; Arguments = @{ Template = 'default'; Children = @(@{ type = 'divider'; divider = @{} }) }; Message = '*-Children*-Template*' }
        @{ Case = 'a time zone without a template'; Arguments = @{ TemplateTimeZone = 'Europe/Vienna' }; Message = '*-TemplateTimeZone*-Template*' }
        @{ Case = 'a template that was not found'; Arguments = @{ Template = $null }; Message = '*Get-NotionTemplate*' }
    ) {
        New-NotionPage -Parent $parent -Title 'A' @Arguments -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

        $problem[-1].Exception.Message | Should -BeLike "The page was not created. $Message"
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should ask for no notifications with -Silent, also for the blocks after the first 100' {
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'b101'; type = 'divider'; divider = @{} })

        $null = New-NotionPage -Parent $parent -Title 'A' -Children (1..101 | ForEach-Object { New-NotionDividerBlock }) -Silent

        $request = @(Get-NotionTestRequest)
        $request | Should -HaveCount 2
        $request.Body.notifications.mode | Should -Be 'silent', 'silent'
    }

    It 'Should send a template together with -Silent' {
        $null = New-NotionPage -Parent $parent -Title 'A' -Template 'default' -Silent
        $sent = (Get-NotionTestRequest).Body
        $sent.template.type | Should -Be 'default'
        $sent.notifications.mode | Should -Be 'silent'
    }

    It 'Should not send notifications without -Silent' {
        $null = New-NotionPage -Parent $parent -Title 'A' -Silent:$false
        (Get-NotionTestRequest).Body.PSObject.Properties.Name | Should -Not -Contain 'notifications'
    }

    It 'Should send nothing with -WhatIf' {
        New-NotionPage -Parent $parent -Title 'A' -WhatIf | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should return nothing when Notion answers with an error' {
        Clear-NotionTestServer
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find page'

        New-NotionPage -Parent $parent -Title 'A' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}
