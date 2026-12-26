# Block: Custom block

[API Reference](https://developers.notion.com/reference/block#custom-block)

```mermaid
classDiagram
    class custom_block_data_source {
        [string] $key
        [string] $data_source_id
        [object] $property_ids_by_key
        ConvertFromObject()
    }
    class custom_block_structure {
        [string] $title
        [string] $definition_id
        [custom_block_data_source[]] $data_sources = @()
        ConvertFromObject()
    }
    class notion_custom_block {
        [notion_blocktype] $type = "custom_block"
        [custom_block_structure] $custom_block
        CanBeCreated()
        ConvertFromObject()
    }
    `custom_block_data_source` <.. `custom_block_structure`:uses
    `custom_block_structure` <.. `notion_custom_block`:uses
    `notion_block` --|> `notion_custom_block`:inherits
```

A block that somebody programmed for Notion. This module can only read it: there is no command that makes one, and commands that send blocks leave it out with a warning.

`property_ids_by_key` maps the names that the custom block uses to the IDs of the properties of the data source.

## Related Classes

- [notion_block](./04_Block.md)
