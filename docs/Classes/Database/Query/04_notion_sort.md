# Query: Sort

[API Reference](https://developers.notion.com/reference/post-database-query-sort)

```mermaid
classDiagram
    class notion_sort {
        [string] $property
        [string] $timestamp
        [string] $direction = "ascending"
        ToRequest()
        ConvertFromObject()
    }
```

A sort order for `Get-NotionDatabaseEntry`, made with `New-NotionSort`: by a property, or by the time an entry was created or edited (`timestamp`). It needs exactly one of the two.

## Related Classes

- [notion_database](../01_Database.md)
