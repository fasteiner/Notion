# Unsupported object

```mermaid
classDiagram
    class notion_unsupported_object {
        [string]$object = "unsupported"
        [string]$type = "unsupported"
        [string]$original_type
        [string]$id
        [object]$raw
        GetObjectClass()
    }
```

`ConvertTo-NotionObject` returns this class for an answer of Notion that has no class in the module or cannot be read. `original_type` is the name Notion uses for the type, `raw` holds the unchanged answer of Notion.
