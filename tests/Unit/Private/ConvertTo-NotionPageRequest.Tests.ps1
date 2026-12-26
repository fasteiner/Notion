BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'ConvertTo-NotionPageRequest' {
    It 'Should return only what was given' {
        InModuleScope Notion {
            (ConvertTo-NotionPageRequest).Count | Should -Be 0
            (ConvertTo-NotionPageRequest -Title 'A').Keys | Should -Be 'properties'
            (ConvertTo-NotionPageRequest -Icon $null).ContainsKey('icon') | Should -BeTrue
        }
    }

    It 'Should not mix up a text property "Title" with the id of the title' {
        InModuleScope Notion {
            $request = ConvertTo-NotionPageRequest -Title 'New' -Properties @{
                Name  = @{ type = 'title'; title = @(@{ type = 'text'; text = @{ content = 'Old' } }) }
                Title = @{ type = 'rich_text'; rich_text = @(@{ type = 'text'; text = @{ content = 'Doctor' } }) }
            }

            $sent = $request.properties | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -AsHashtable
            $sent.Keys | Sort-Object -CaseSensitive | Should -BeExactly ('title', 'Title' | Sort-Object -CaseSensitive)
            $sent['Title'].rich_text[0].text.content | Should -Be 'Doctor'
            $sent['title'].title[0].text.content | Should -Be 'New'
        }
    }

    It 'Should send a property named <_>, like a member of a hashtable' -ForEach 'Count', 'Keys' {
        InModuleScope Notion -Parameters @{ Name = $_ } {
            $properties = [notion_pageproperties]::ConvertFromObject(("{`"$Name`":{`"id`":`"a`",`"type`":`"number`",`"number`":5}}" | ConvertFrom-Json))
            $request = ConvertTo-NotionPageRequest -Properties $properties -ErrorAction Stop
            $sent = $request.properties | ConvertTo-Json -Depth 9 | ConvertFrom-Json -AsHashtable
            $sent[$Name].number | Should -Be 5
        }
    }

    It 'Should leave out other properties with -TitleOnly and warn' {
        InModuleScope Notion {
            $request = ConvertTo-NotionPageRequest -TitleOnly -Properties @{ Price = @{ type = 'number'; number = 5 } } -WarningVariable warning -WarningAction SilentlyContinue
            $request.Count | Should -Be 0
            "$warning" | Should -Match 'Price'
        }
    }
}
