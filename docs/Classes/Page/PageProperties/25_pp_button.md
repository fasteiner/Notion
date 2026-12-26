# PageProperty: Button

[API Reference](https://developers.notion.com/reference/page-property-values#button)

```mermaid
classDiagram
    class notion_button_page_property {
        [hashtable] $button
        ConvertFromObject()
    }
    `PagePropertiesBase` --|> `notion_button_page_property`:inherits
```

Read only: the API neither shows what the button does nor presses it.

## Related Classes

- [PagePropertiesBase](./00_pp_base.md)
