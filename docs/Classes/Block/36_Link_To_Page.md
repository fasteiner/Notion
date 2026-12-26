# Block: Link to page

[API Reference](https://developers.notion.com/reference/patch-block-children)

```mermaid
classDiagram
    class link_to_page_structure {
        [notion_link_to_page_type] $type
        [string] $page_id
        [string] $database_id
        [string] $comment_id
        ConvertFromObject()
    }
    class notion_link_to_page_block {
        [notion_blocktype] $type = "link_to_page"
        [link_to_page_structure] $link_to_page
        ConvertFromObject()
    }
    `link_to_page_structure` <.. `notion_link_to_page_block`:uses
    `notion_block` --|> `notion_link_to_page_block`:inherits
```

A link to a page, a database or a comment, made with `New-NotionLinkToPageBlock`. `type` says which of the three IDs is set, see [notion_link_to_page_type](../../Enums/Block/02_link_to_page_type.md).

## Related Classes

- [notion_block](./04_Block.md)
