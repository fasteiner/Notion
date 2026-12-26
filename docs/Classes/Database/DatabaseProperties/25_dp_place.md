# DatabaseProperty: Place

[API Reference](https://developers.notion.com/reference/property-object#place)

```mermaid
classDiagram
    class notion_place_database_property {
        [hashtable] $place
        ConvertFromObject()
    }
    `notion_empty_database_property` --|> `notion_place_database_property`:inherits
```

The values are coordinates with an optional name and address, see [notion_place](../../Page/PageProperties/26_pp_place.md). Notion cannot turn a property of this type into another type.

The type has no configuration, so the field is an empty hashtable.

## Related Classes

- [DatabasePropertiesBase](./00_dp_DatabasePropertiesBase.md)
