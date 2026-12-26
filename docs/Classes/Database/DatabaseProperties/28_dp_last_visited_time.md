# DatabaseProperty: Last visited time

[API Reference](https://developers.notion.com/reference/create-a-database)

```mermaid
classDiagram
    class notion_last_visited_time_database_property {
        [hashtable] $last_visited_time
        ConvertFromObject()
    }
    `notion_empty_database_property` --|> `notion_last_visited_time_database_property`:inherits
```

The documentation lists the type, but the API refuses to create it. This module can only read it.

The type has no configuration, so the field is an empty hashtable.

## Related Classes

- [DatabasePropertiesBase](./00_dp_DatabasePropertiesBase.md)
