# Unsupported object

```mermaid
classDiagram
    class notion_unsupported_object {
        [string]$object = "unsupported"
        [string]$original_type
        [string]$id
        [object]$raw
    }
```

`ConvertTo-NotionObject` returns this class for an object of a type the module does not know. `original_type` is the name Notion uses for the type, `raw` holds the unchanged answer of Notion.
