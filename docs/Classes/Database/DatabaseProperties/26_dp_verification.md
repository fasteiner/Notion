# DatabaseProperty: Verification

[API Reference](https://developers.notion.com/reference/property-object#verification)

```mermaid
classDiagram
    class notion_verification_database_property {
        [hashtable] $verification
        ConvertFromObject()
    }
    `notion_empty_database_property` --|> `notion_verification_database_property`:inherits
```

Shows whether a page of a wiki is verified. Notion creates the property for a wiki, the API cannot create it.

The type has no configuration, so the field is an empty hashtable.

## Related Classes

- [DatabasePropertiesBase](./00_dp_DatabasePropertiesBase.md)
