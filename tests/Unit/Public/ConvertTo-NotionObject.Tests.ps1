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
        $value = '{"object":"new_object","id":"d1","title":[{"plain_text":"Tasks"}]}' | ConvertFrom-Json

        $result = $value | ConvertTo-NotionObject

        $result.GetType().Name | Should -Be "notion_unsupported_object"
        $result.object | Should -Be "unsupported"
        $result.type | Should -Be "unsupported"
        $result.original_type | Should -Be "new_object"
        $result.id | Should -Be "d1"
        $result.raw.title[0].plain_text | Should -Be "Tasks"
    }

    It "should keep an entry of a list that has no object type" {
        $result = @{ object = "list"; results = @(@{ id = "e1"; name = "bufo" }) } | ConvertTo-NotionObject

        $result.GetType().Name | Should -Be "notion_unsupported_object"
        $result.raw.name | Should -Be "bufo"
    }

    It "should convert what follows an unknown object" {
        $result = @{ object = "new_object"; id = "d1" }, @{ object = "block"; parent = @{ type = "page_id"; page_id = "p1" }; type = "paragraph"; paragraph = @{ rich_text = @() } } | ConvertTo-NotionObject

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
        $output = @{ object = "new_object"; id = "d1" } | ConvertTo-NotionObject 6>&1

        @($output).Count | Should -Be 1
    }

    It "should convert a comment" {
        # https://developers.notion.com/reference/comment-object
        $json = @'
{
  "object": "comment",
  "id": "7a793800-3e55-4d5e-8009-2261de026179",
  "parent": { "type": "page_id", "page_id": "5c6a2821-6bb1-4a7e-b6e1-c50111515c3d" },
  "discussion_id": "f4be6752-a539-4da2-a8a9-c3953e13bc0b",
  "created_time": "2022-07-15T21:17:00.000Z",
  "last_edited_time": "2022-07-15T21:17:00.000Z",
  "created_by": { "object": "user", "id": "e450a39e-9051-4d36-bc4e-8581611fc592" },
  "rich_text": [
    {
      "type": "text",
      "text": { "content": "Hello ", "link": null },
      "annotations": { "bold": false, "italic": false, "strikethrough": false, "underline": false, "code": false, "color": "default" },
      "plain_text": "Hello ",
      "href": null
    },
    {
      "type": "text",
      "text": { "content": "world", "link": null },
      "annotations": { "bold": true, "italic": false, "strikethrough": false, "underline": false, "code": false, "color": "default" },
      "plain_text": "world",
      "href": null
    }
  ]
}
'@
        $comment = $json | ConvertFrom-Json | ConvertTo-NotionObject

        $comment.GetType().Name | Should -Be "notion_comment"
        $comment.id | Should -Be "7a793800-3e55-4d5e-8009-2261de026179"
        $comment.rich_text.plain_text | Should -Be @("Hello ", "world")
        $comment.created_by.id | Should -Be "e450a39e-9051-4d36-bc4e-8581611fc592"
        $comment.created_time | Should -Be "2022-07-15T21:17:00.000Z"
    }

    It "should convert a comment that has only an id" {
        $comment = @{ object = "comment"; id = "c1" } | ConvertTo-NotionObject

        $comment.GetType().Name | Should -Be "notion_comment"
        $comment.id | Should -Be "c1"
        $comment.created_time | Should -BeNullOrEmpty
        $comment.rich_text | Should -BeNullOrEmpty
    }

    It "should keep an entry it cannot read and convert the next one" {
        $list = @{
            object  = "list"
            results = @(
                @{ object = "comment"; id = "c1"; rich_text = @(@{ type = "text"; text = @{ content = "x" }; annotations = @{ color = "no color" } }) }
                @{ object = "user"; id = "u1"; type = "person"; name = "Jane" }
            )
        }

        $result = $list | ConvertTo-NotionObject

        $result.ForEach({ $_.GetType().Name }) | Should -Be @("notion_unsupported_object", "notion_people_user")
        $result[0].original_type | Should -Be "comment"
        $result[0].raw.id | Should -Be "c1"
    }

    It "should refuse <Name>" -ForEach @(
        @{ Name = "an unknown object without an id"; Value = @{ object = "blok" }; Message = "*blok*" }
        @{ Name = "a hashtable that is no Notion object"; Value = @{ Name = "x" }; Message = "*object*" }
        @{ Name = "an error of Notion"; Value = @{ object = "error"; status = 404; code = "object_not_found"; message = "Could not find page" }; Message = "*object_not_found*Could not find page*" }
        @{ Name = "JSON text"; Value = '{"object":"page"}'; Message = "*ConvertFrom-Json*" }
        @{ Name = "a number"; Value = 5; Message = "*Int32*" }
        @{ Name = "a file"; Value = [System.IO.FileInfo]::new("page.json"); Message = "*FileInfo*" }
        @{ Name = "a wrong entry in a list"; Value = @{ object = "list"; results = @(@{ Name = "x" }) }; Message = "*object*" }
    ) {
        { $Value | ConvertTo-NotionObject } | Should -Throw $Message
    }

    It "should return the properties of a page unchanged" {
        $page = @{ object = "page"; id = "p1"; parent = @{ type = "workspace"; workspace = $true }; properties = @{ Done = @{ id = "a"; type = "checkbox"; checkbox = $true } } } |
            ConvertTo-NotionObject

        $result = ConvertTo-NotionObject -InputObject $page.properties

        $result.GetType().Name | Should -Be "notion_pageproperties"
        $result["Done"].checkbox | Should -BeTrue
    }

    It "should know every class that has an object type of its own" {
        # a new class (notion_file_upload, notion_page_markdown ...) needs no change in the command
        $types = InModuleScope Notion {
            [notion_page].Assembly.GetTypes().Where({ $_.Name -like "notion_*" -and $_.BaseType -eq [object] -and $_.GetProperty("object") -and $_.GetConstructor([type[]]@()) }).ForEach({ $_::new().object }) | Sort-Object -Unique
        }
        $types | Should -Contain "page"
        foreach ($type in $types.Where({ $_ -ne "unsupported" }))
        {
            $value = @{ object = $type; id = "x1"; type = "paragraph"; parent = @{ type = "workspace"; workspace = $true }; properties = @{} }
            if ($type -eq "block") { $value.paragraph = @{ rich_text = @() } }

            (ConvertTo-NotionObject $value).GetType().Name | Should -Not -Be "notion_unsupported_object" -Because $type
        }
    }

    # https://developers.notion.com/reference/retrieve-a-page-property, as -Raw of Invoke-NotionApiCall returns it
    It "should return the result of a rollup, which is next to the results: <Name>" -ForEach @(
        @{ Name = "number"; Type = "number"; Value = 42; Results = @(@{ object = "property_item"; id = "r"; type = "relation"; relation = @{ id = "p1" } }) }
        @{ Name = "number without entries"; Type = "number"; Value = 0; Results = @() }
        @{ Name = "date"; Type = "date"; Value = @{ start = "2026-12-27"; end = $null; time_zone = $null }; Results = @(@{ object = "property_item"; id = "r"; type = "relation"; relation = @{ id = "p1" } }) }
    ) {
        $answer = @{
            object = "list"; type = "property_item"; has_more = $false; next_cursor = $null; results = $Results
            property_item = @{ id = "ro"; type = "rollup"; next_url = $null; rollup = @{ type = $Type; $Type = $Value; function = "sum" } }
        } | ConvertTo-Json -Depth 9 | ConvertFrom-Json

        $result = $answer | ConvertTo-NotionObject

        @($result) | Should -HaveCount 1
        $result.GetType().Name | Should -Be "notion_rollup_page_property"
        $result.id | Should -Be "ro"
        $result.rollup.type | Should -Be $Type
        ($Type -eq "date" ? $result.rollup.date.start : $result.rollup.number) | Should -Be ($Type -eq "date" ? "2026-12-27" : $Value)
    }

    It "should return the entries of every other property list as before: <Name>" -ForEach @(
        @{ Name = "relation"; Item = @{ type = "relation"; relation = @{} }; Entry = @{ type = "relation"; relation = @{ id = "p1" } }; Class = "notion_relation_page_property" }
        @{ Name = "people"; Item = @{ type = "people"; people = @{} }; Entry = @{ type = "people"; people = @{ object = "user"; id = "u1" } }; Class = "notion_people_page_property" }
        @{ Name = "rollup without a result yet, because it is one part of the answer"; Item = @{ type = "rollup"; rollup = @{ type = "incomplete"; incomplete = @{}; function = "sum" } }; Entry = @{ type = "relation"; relation = @{ id = "p1" } }; Class = "notion_relation_page_property" }
        @{ Name = "rollup that shows the values"; Item = @{ type = "rollup"; rollup = @{ type = "array"; array = @(); function = "show_original" } }; Entry = @{ type = "number"; number = 1 }; Class = "notion_number_page_property" }
    ) {
        $entries = 1..2 | ForEach-Object { @{ object = "property_item"; id = "a" } + $Entry }
        $answer = @{ object = "list"; type = "property_item"; results = @($entries); property_item = @{ id = "a" } + $Item } | ConvertTo-Json -Depth 9 | ConvertFrom-Json

        $result = $answer | ConvertTo-NotionObject

        $result.ForEach({ $_.GetType().Name }) | Should -Be @($Class, $Class)
    }
}
