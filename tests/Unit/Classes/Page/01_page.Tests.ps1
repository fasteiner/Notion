BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'notion_page' {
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
