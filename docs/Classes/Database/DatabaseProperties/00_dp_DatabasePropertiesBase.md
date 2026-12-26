# DatabaseProperty_Base

All database objects include a child properties object.
This properties object is composed of individual database property objects.
These property objects define the database schema and are rendered in the Notion UI as database columns.

[API Reference: Property Object](https://developers.notion.com/reference/property-object)

```mermaid
classDiagram
    class DatabasePropertiesBase {
        [string] $id
        [string] $name
        [object] $description
        [string] $type
        CanWrite()
        ToRequest()
        ConvertFromObject()
    }
    class notion_unsupported_database_property {
        [string] $original_type
        [object] $raw
        ConvertFromObject()
    }
    `DatabasePropertiesBase` --|> `notion_unsupported_database_property`:inherits
```

## Reading

`ConvertFromObject()` finds the class by the name of the type: `rich_text` is a `notion_rich_text_database_property`.
A new type only needs a class that follows this rule.

- A property that Notion returned is always kept. If its type is unknown or its configuration cannot be read, it becomes a
  `notion_unsupported_database_property` with the type as Notion names it (`original_type`) and the unchanged answer (`raw`).
- Input without an id has to be correct, otherwise `ConvertFromObject()` throws. The type can be left out as in the examples
  of Notion: `@{ number = @{ format = "euro" } }`.

## Sending

- `ToRequest()` returns only the configuration of the type, without anything that was not given. So Notion keeps, for
  example, the options of a column that is only renamed.
- `CanWrite()` is `$false` for buttons, verifications, locations, last visited times and unsupported properties. `GetSkipped()` of
  [notion_databaseproperties](./01_dp.md) names them. They are never sent as null, which would delete the column.
