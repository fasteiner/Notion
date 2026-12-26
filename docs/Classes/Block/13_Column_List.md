# Block: Column_List

[API reference](https://developers.notion.com/reference/block#column-list-and-column)

```mermaid
classDiagram
    class notion_column_list_block {
        [notion_blocktype] $type = "column_list"
        [column_list_structure] $column_list
        ConvertFromObject()
    }
    `notion_block` --|> `notion_column_list_block`:inherits
    class column_list_structure {
        [notion_column_block[]] $children
        add()
        ConvertFromObject()
    }
    `notion_column_list_block` --> `column_list_structure`
```
