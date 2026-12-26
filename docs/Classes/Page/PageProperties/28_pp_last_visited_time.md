# PageProperty: Last visited time

[API Reference](https://developers.notion.com/reference/page-property-values)

```mermaid
classDiagram
    class notion_last_visited_time_page_property {
        [object] $last_visited_time
        IsReadOnly()
        ConvertFromObject()
    }
    `PagePropertiesBase` --|> `notion_last_visited_time_page_property`:inherits
```

Read only. Notion does not document the value, a timestamp is expected. It is `$null` when there was no visit.

## Related Classes

- [PagePropertiesBase](./00_pp_base.md)
