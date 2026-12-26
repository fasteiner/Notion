# Parent: Data source

[API Reference](https://developers.notion.com/reference/parent-object#data-source-parent)

```mermaid
classDiagram
    class notion_data_source_parent {
        [string] $data_source_id
        [string] $database_id
        ToRequest()
        ConvertFromObject()
    }
    `notion_parent` --|> `notion_data_source_parent`:inherits
```

`$database_id` is the database of the data source, where Notion returns it. It is not sent.

## Related classes

- [notion_parent](./00_parent.md)
- [notion_data_source](../Database/02_data_source.md)
