BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'notion_view' {
    BeforeAll {
        # https://developers.notion.com/guides/data-apis/working-with-views, shortened
        $json = @'
{
  "object": "view",
  "id": "a3f1b2c4-5678-4def-abcd-1234567890ab",
  "parent": { "type": "database_id", "database_id": "248104cd-477e-80fd-b757-e945d38000bd" },
  "data_source_id": "248104cd-477e-80af-bc30-000bd28de8f9",
  "name": "High priority items",
  "type": "table",
  "filter": { "property": "Priority", "select": { "equals": "High" } },
  "sorts": [ { "property": "Last ordered", "direction": "descending" } ],
  "quick_filters": { "Status": { "status": { "equals": "In progress" } } },
  "configuration": { "type": "table", "properties": [ { "property_id": "title", "visible": true, "width": 300 } ], "wrap_cells": false },
  "created_time": "2026-01-15T10:30:00.000Z",
  "last_edited_time": "2026-01-20T14:22:00.000Z",
  "created_by": { "object": "user", "id": "e7f3a4b2-1234-5678-9abc-def012345678" },
  "last_edited_by": { "object": "user", "id": "e7f3a4b2-1234-5678-9abc-def012345678" },
  "url": "https://www.notion.com/example/248104cd477e80fdb757e945d38000bd?v=a3f1b2c45678"
}
'@
    }

    It 'Should read every field' {
        $view = [notion_view]::ConvertFromObject(($json | ConvertFrom-Json))

        $view.id | Should -Be 'a3f1b2c4-5678-4def-abcd-1234567890ab'
        $view.parent.database_id | Should -Be '248104cd-477e-80fd-b757-e945d38000bd'
        $view.data_source_id | Should -Be '248104cd-477e-80af-bc30-000bd28de8f9'
        $view.name | Should -Be 'High priority items'
        $view.type | Should -Be 'table'
        $view.created_time | Should -Be '2026-01-15T10:30:00.000Z'
        $view.last_edited_by.id | Should -Be 'e7f3a4b2-1234-5678-9abc-def012345678'
        $view.url | Should -Match 'v=a3f1b2c45678$'
    }

    It 'Should keep filter, sorts, quick filters and configuration as Notion sent them' {
        $value = $json | ConvertFrom-Json

        $view = [notion_view]::ConvertFromObject($value)

        foreach ($name in 'filter', 'sorts', 'quick_filters', 'configuration')
        {
            ConvertTo-Json $view.$name -Depth 9 -Compress | Should -BeExactly (ConvertTo-Json $value.$name -Depth 9 -Compress)
        }
    }

    It 'Should read a view with a type, a filter and an operator the module does not know' {
        $view = [notion_view]::ConvertFromObject(('{"object":"view","id":"v1","type":"hologram","filter":{"property":"a","status":{"group_equals":"Done"}}}' | ConvertFrom-Json))

        $view.type | Should -Be 'hologram'
        $view.filter.status.group_equals | Should -Be 'Done'
    }

    It 'Should leave empty what is empty' {
        $view = [notion_view]::ConvertFromObject(('{"object":"view","id":"v1","data_source_id":null,"filter":null,"sorts":null,"configuration":null}' | ConvertFrom-Json))

        $view.id | Should -Be 'v1'
        foreach ($name in 'parent', 'data_source_id', 'filter', 'sorts', 'quick_filters', 'configuration', 'created_time', 'created_by')
        {
            $view.$name | Should -BeNullOrEmpty -Because $name
        }
    }

    It 'Should return a view unchanged and nothing for nothing' {
        $view = [notion_view]::new()

        [object]::ReferenceEquals([notion_view]::ConvertFromObject($view), $view) | Should -BeTrue
        [notion_view]::ConvertFromObject($null) | Should -BeNullOrEmpty
    }
}
