# PageProperty: Base

[API Reference](https://developers.notion.com/reference/page-property-values)

```mermaid
classDiagram
    class PagePropertiesBase {
        [string] $id
        [string] $type
        IsReadOnly()
        CanWrite()
        ToRequest()
        ConvertFromObject()
        ConvertFromPropertyItem()
    }
    class notion_unsupported_page_property {
        [string] $original_type
        [object] $raw
        ConvertFromObject()
    }
    `PagePropertiesBase` --|> `notion_unsupported_page_property`:inherits
```
