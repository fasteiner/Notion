# Query: Compound filter

[API Reference](https://developers.notion.com/reference/post-database-query-filter#compound-filter-conditions)

```mermaid
classDiagram
    class notion_compound_filter {
        [string] $operator
        [notion_filter[]] $filters = @()
        ToRequest()
    }
    `notion_filter` <.. `notion_compound_filter`:uses
    `notion_filter` --|> `notion_compound_filter`:inherits
```

Several filters, all of which (`and`) or at least one of which (`or`) must match. A list without a filter is refused: Notion would return all entries.

## Related Classes

- [notion_filter](./01_notion_filter.md)
