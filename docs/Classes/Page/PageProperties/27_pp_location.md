# PageProperty: Location

[API Reference](https://developers.notion.com/reference/page-property-values)

```mermaid
classDiagram
    class notion_location_page_property {
        [object] $location
        IsReadOnly()
        ConvertFromObject()
    }
    `PagePropertiesBase` --|> `notion_location_page_property`:inherits
```

Read only. Notion does not document the value, so it is kept as the API returns it.

## Related Classes

- [PagePropertiesBase](./00_pp_base.md)
