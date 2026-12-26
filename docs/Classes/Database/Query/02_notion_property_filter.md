# Query: Property filter

[API Reference](https://developers.notion.com/reference/post-database-query-filter#the-filter-object)

```mermaid
classDiagram
    class notion_property_filter {
        [string] $property
        [string] $timestamp
        [string] $type
        [string] $aggregation
        [string] $result_type
        [string] $operator
        [System.Object] $value
        ForTimestamp()
        NeedsValue()
        ToRequest()
        TryConvert()
    }
    `notion_filter` --|> `notion_property_filter`:inherits
```

One condition on a property, or on the time an entry was created or edited (`timestamp`). The class checks that the operator fits the type of the property.

- `aggregation`, only for a rollup of several values: whether any, every or none of them must match.
- `result_type`, for a formula or a rollup: the type of the result.

## Related Classes

- [notion_filter](./01_notion_filter.md)
