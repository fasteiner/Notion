# DatabaseProperty: Rollup

[API Reference](https://developers.notion.com/reference/property-object#rollup)

```mermaid
classDiagram
    class notion_rollup_database_property_structure {
        [string] $function
        [string] $relation_property_id
        [string] $relation_property_name
        [string] $rollup_property_id
        [string] $rollup_property_name
        ConvertFromObject()
    }
    class notion_rollup_database_property {
        [notion_rollup_database_property_structure] $rollup
        ToRequest()
        ConvertFromObject()
    }
    `DatabasePropertiesBase` --|> `notion_rollup_database_property`:inherits
    `notion_rollup_database_property` ..> `notion_rollup_database_property_structure`:uses
```

## Remarks

This is the definition of a rollup: the relation it follows, the property it reads there and the function it applies.
The result on a page is a [notion_rollup](../../General/17_rollup.md).

```powershell
[notion_rollup_database_property]::new("Tasks", "Estimate", "sum")
```

The function, the relation and the property are needed, the last two by name or by id. If a name and an id are set,
the name is sent. If one request renames the relation and changes the rollup, the rollup needs the new name of the relation.
A rollup that was read still has the old one.

## Related Classes

- [DatabasePropertiesBase](./00_dp_DatabasePropertiesBase.md)
- [notion_rollup](../../General/17_rollup.md)
