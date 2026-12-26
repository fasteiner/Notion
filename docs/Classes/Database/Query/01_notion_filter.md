# Query: Filter

[API Reference](https://developers.notion.com/reference/post-database-query-filter)

```mermaid
classDiagram
    class notion_filter {
        ToRequest()
        ConvertFromObject()
    }
```

The base of all filters for `Get-NotionDatabaseEntry`. `ConvertFromObject()` takes a hashtable in the format of the API and finds the right class. A filter that has no class of its own is kept as a plain `notion_filter` and sent unchanged.

`New-NotionFilter` makes filters without knowing that format.

## Related Classes

- [notion_property_filter](./02_notion_property_filter.md)
- [notion_compound_filter](./03_notion_compound_filter.md)
