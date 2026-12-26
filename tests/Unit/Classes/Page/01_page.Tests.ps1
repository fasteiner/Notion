BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

BeforeAll {
    # https://developers.notion.com/reference/page
    $json = @'
{ "object": "page", "id": "be633bf1-dfa0-436d-b259-571129a590e5",
  "created_time": "2022-10-24T22:54:00.000Z", "last_edited_time": "2023-03-08T18:25:00.000Z",
  "created_by": { "object": "user", "id": "c2f20311-9e54-4d11-8c79-7398424ae41e" },
  "last_edited_by": { "object": "user", "id": "9188c6a5-7381-452f-b3dc-d4865aa89bdf" },
  "cover": null, "icon": { "type": "emoji", "emoji": "\ud83d\udc1e" },
  "parent": { "type": "database_id", "database_id": "a1d8501e-1ac1-43e9-a6bd-ea9fe6c8822b" },
  "archived": true, "in_trash": true,
  "properties": { "Due date": { "id": "M%3BBw", "type": "date", "date": { "start": "2023-02-23", "end": null, "time_zone": null } } },
  "url": "https://www.notion.so/Bug-bash-be633bf1dfa0436db259571129a590e5", "public_url": null }
'@
}

Describe 'notion_page' {
    It 'is read as the API returns it' {
        $page = [notion_page]::ConvertFromObject(($json | ConvertFrom-Json))
        $page.id | Should -Be 'be633bf1-dfa0-436d-b259-571129a590e5'
        $page.created_time | Should -BeExactly '2022-10-24T22:54:00.000Z'
        $page.last_edited_time | Should -BeExactly '2023-03-08T18:25:00.000Z'
        $page.created_by.id | Should -Be 'c2f20311-9e54-4d11-8c79-7398424ae41e'
        $page.last_edited_by.id | Should -Be '9188c6a5-7381-452f-b3dc-d4865aa89bdf'
        $page.icon.emoji | Should -Be ([char]::ConvertFromUtf32(0x1F41E))
        $page.cover | Should -BeNullOrEmpty
        $page.parent.database_id | Should -Be 'a1d8501e-1ac1-43e9-a6bd-ea9fe6c8822b'
        $page.archived | Should -BeTrue
        $page.in_trash | Should -BeTrue
        $page.properties['Due date'].date.start | Should -Be '2023-02-23'
        $page.url | Should -Match 'Bug-bash'
    }

    It 'is created below <Case>' -ForEach @(
        @{ Case = 'a parent object'; Parent = { [notion_page_parent]::new('p1') } }
        @{ Case = 'a hashtable'; Parent = { @{ type = 'page_id'; page_id = 'p1' } } }
    ) {
        $properties = [notion_pageproperties]::ConvertFromObject(@{ title = @{ title = 'Launch' } })
        $page = [notion_page]::new((& $Parent), $properties)
        $page.parent | Should -BeOfType [notion_page_parent]
        $page.parent.page_id | Should -Be 'p1'
        $page.properties['title'].title[0].plain_text | Should -Be 'Launch'
    }

    It 'takes properties in the form of the Notion examples' {
        $page = [notion_page]::new([notion_page_parent]::new('p1'), @{ Price = @{ number = 5 } })
        $page.properties['Price'] | Should -BeOfType [notion_number_page_property]
    }

    It 'is not made of <Case>' -ForEach @(
        @{ Case = 'a database'; Value = [pscustomobject]@{ object = 'database'; id = 'd1' } }
        @{ Case = 'an object without its kind'; Value = [pscustomobject]@{ id = 'p1' } }
        @{ Case = 'a text'; Value = 'page' }
    ) {
        { [notion_page]::ConvertFromObject($Value) } | Should -Throw '*page*'
    }

    It 'stays nothing when there is nothing, and stays the same page' {
        $null -eq [notion_page]::ConvertFromObject($null) | Should -BeTrue
        $page = [notion_page]::new('Launch')
        [object]::ReferenceEquals([notion_page]::ConvertFromObject($page), $page) | Should -BeTrue
    }

    It 'Should keep everything from JSON to the class and back' {
        InModuleScope Notion {
            # https://developers.notion.com/reference/page, shortened
            $json = '{"object":"page","id":"be633bf1-dfa0-436d-b259-571129a590e5","created_time":"2022-10-24T22:54:00.000Z",
                "last_edited_time":"2023-03-08T18:25:00.000Z","archived":false,"in_trash":false,"is_locked":true,
                "cover":null,"icon":{"type":"emoji","emoji":"x"},
                "parent":{"type":"database_id","database_id":"a1d8501e-1ac1-43e9-a6bd-ea9fe6c8822b"},
                "properties":{"Price":{"id":"BJXS","type":"number","number":2.5}},
                "url":"https://www.notion.so/Bug-bash-be633bf1dfa0436db259571129a590e5","public_url":null}'

            $first = [notion_page]::ConvertFromObject(($json | ConvertFrom-Json))
            $page = [notion_page]::ConvertFromObject(($first | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json))

            $page.id | Should -Be 'be633bf1-dfa0-436d-b259-571129a590e5'
            $page.created_time | Should -Be '2022-10-24T22:54:00.000Z'
            $page.last_edited_time | Should -Be '2023-03-08T18:25:00.000Z'
            $page.is_locked | Should -BeTrue
            $page.in_trash | Should -BeFalse
            $page.icon.emoji | Should -Be 'x'
            $page.cover | Should -BeNullOrEmpty
            $page.parent.database_id | Should -Be 'a1d8501e-1ac1-43e9-a6bd-ea9fe6c8822b'
            $page.properties['Price'].number | Should -Be 2.5
            $page.url | Should -BeLike 'https://www.notion.so/*'
        }
    }

    It 'Should not make up what a partial page does not have' {
        InModuleScope Notion {
            $page = [notion_page]::ConvertFromObject([pscustomobject]@{ object = 'page'; id = 'p1' })

            $page.id | Should -Be 'p1'
            $page.created_time | Should -BeNullOrEmpty
            $page.last_edited_time | Should -BeNullOrEmpty
        }
    }
}
