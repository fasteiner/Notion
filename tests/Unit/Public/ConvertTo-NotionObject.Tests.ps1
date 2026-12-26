BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "ConvertTo-NotionObject" {
    It "should convert a list object correctly" {
        $input = @{
            object  = "list"
            results = @(
                @{
                    object = "block"
                    parent = @{ type = "page_id"; page_id = "p1" }
                    type   = "paragraph"
                    paragraph = @{
                        rich_text = @(
                            @{
                                type       = "text"
                                text       = @{ content = "Sample text" }
                                plain_text = "Sample text"
                            }
                        )
                    }
                },
                @{
                    object = "block"
                    parent = @{ type = "page_id"; page_id = "p1" }
                    type   = "heading_1"
                    heading_1 = @{
                        rich_text = @(
                            @{
                                type       = "text"
                                text       = @{ content = "Heading 1" }
                                plain_text = "Heading 1"
                            }
                        )
                    }
                }
            )
        }
        $result = $input | ConvertTo-NotionObject
        $result.GetType().Name | Should -Be "Object[]"
        $result[0] | Should -BeOfType "notion_paragraph_block"
        $result[1] | Should -BeOfType "notion_heading_1_block"
    }

    It "should return nothing for an empty list" {
        @{ object = "list"; results = @() } | ConvertTo-NotionObject | Should -BeNullOrEmpty
    }

    It "should convert the pages and databases of a search result in their order" {
        # https://developers.notion.com/reference/post-search, version 2022-06-28
        $json = @'
{
  "object": "list",
  "type": "page_or_database",
  "page_or_database": {},
  "has_more": false,
  "next_cursor": null,
  "results": [
    {
      "object": "database",
      "id": "668d797c-76fa-4934-9b05-ad288df2d136",
      "created_time": "2020-03-17T19:10:00.000Z",
      "last_edited_time": "2021-07-08T23:50:00.000Z",
      "title": [ { "type": "text", "text": { "content": "Grocery List", "link": null }, "plain_text": "Grocery List", "href": null } ],
      "parent": { "type": "page_id", "page_id": "98ad959b-2b6a-4774-80ee-00246fb0ea9b" },
      "properties": { "In stock": { "id": "fk%5EY", "name": "In stock", "type": "checkbox", "checkbox": {} } }
    },
    {
      "object": "page",
      "id": "59833787-2cf9-4fdf-8782-e53db20768a5",
      "created_time": "2022-03-01T19:05:00.000Z",
      "last_edited_time": "2022-07-06T20:25:00.000Z",
      "parent": { "type": "database_id", "database_id": "668d797c-76fa-4934-9b05-ad288df2d136" },
      "properties": { "In stock": { "id": "fk%5EY", "type": "checkbox", "checkbox": true } }
    }
  ]
}
'@
        $result = $json | ConvertFrom-Json | ConvertTo-NotionObject

        $result.ForEach({ $_.GetType().Name }) | Should -Be @("notion_database", "notion_page")
        $result[0].title[0].plain_text | Should -Be "Grocery List"
        $result[1].properties["In stock"].checkbox | Should -BeTrue
    }

    It "should convert a block object with paragraph type correctly" {
        $input = @{
            object = "block"
            parent = @{ type = "page_id"; page_id = "p1" }
            type   = "paragraph"
        }
        $result = $input | ConvertTo-NotionObject
        $result | Should -Not -BeNullOrEmpty
        $result.type | Should -Be "paragraph"
        $result | Should -BeOfType "notion_paragraph_block"
    }

    It "should convert a block object with heading_1 type correctly" {
        $input = @{
            object = "block"
            parent = @{ type = "page_id"; page_id = "p1" }
            type   = "heading_1"
        }
        $result = $input | ConvertTo-NotionObject
        $result | Should -Not -BeNullOrEmpty
        $result.type | Should -Be "heading_1"
        $result | Should -BeOfType "notion_heading_1_block"
    }

    It "should convert a page object correctly" {
        $input = @{
            object = "page"
            parent = @{ type = "workspace"; workspace = $true }
        }
        $result = $input | ConvertTo-NotionObject
        $result | Should -Not -BeNullOrEmpty
    }

    It "should keep an object of an unknown type with its data" {
        $value = '{"object":"data_source","id":"d1","title":[{"plain_text":"Tasks"}]}' | ConvertFrom-Json

        $result = $value | ConvertTo-NotionObject

        $result.GetType().Name | Should -Be "notion_unsupported_object"
        $result.object | Should -Be "unsupported"
        $result.original_type | Should -Be "data_source"
        $result.id | Should -Be "d1"
        $result.raw.title[0].plain_text | Should -Be "Tasks"
    }

    It "should keep an entry of a list that has no object type" {
        $result = @{ object = "list"; results = @(@{ id = "e1"; name = "bufo" }) } | ConvertTo-NotionObject

        $result.GetType().Name | Should -Be "notion_unsupported_object"
        $result.raw.name | Should -Be "bufo"
    }

    It "should convert what follows an unknown object" {
        $result = @{ object = "data_source"; id = "d1" }, @{ object = "block"; parent = @{ type = "page_id"; page_id = "p1" }; type = "paragraph"; paragraph = @{ rich_text = @() } } | ConvertTo-NotionObject

        $result.Count | Should -Be 2
        $result[1] | Should -BeOfType "notion_paragraph_block"
    }

    It "should return an object that is converted already unchanged" {
        $page = [notion_page]::new()

        [object]::ReferenceEquals(($page | ConvertTo-NotionObject), $page) | Should -BeTrue
    }

    It "should return nothing for an empty answer" {
        $null | ConvertTo-NotionObject | Should -BeNullOrEmpty
    }

    It "should write nothing to the console" {
        $output = @{ object = "data_source"; id = "d1" } | ConvertTo-NotionObject 6>&1

        @($output).Count | Should -Be 1
    }
}
