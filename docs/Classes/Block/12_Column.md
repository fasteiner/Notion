# Block: Column

[API reference](# https://developers.notion.com/reference/block#column)

```mermaid
classDiagram
    class notion_column_block {
        [notion_blocktype] $type = "column"
        [column_structure] $column
        ConvertFromObject()
    }
    `notion_block` --|> `notion_column_block`:inherits
    class column_structure {
        [notion_block[]] $children
        [nullable[double]] $width_ratio
        ConvertFromObject()
    }
    `notion_column_block` --> `column_structure`
```
