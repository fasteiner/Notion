# DatabaseProperty: Button

[API Reference](https://developers.notion.com/reference/property-object#button)

```mermaid
classDiagram
    class notion_button_database_property {
        [hashtable] $button
        ConvertFromObject()
    }
    `notion_empty_database_property` --|> `notion_button_database_property`:inherits
```

The API neither shows what a button does nor lets us create one. Buttons are made in Notion.

The type has no configuration, so the field is an empty hashtable.

## Related Classes

- [DatabasePropertiesBase](./00_dp_DatabasePropertiesBase.md)
