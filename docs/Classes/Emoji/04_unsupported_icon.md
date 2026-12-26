# Emoji: Unsupported icon

[API Reference](https://developers.notion.com/reference/emoji-and-icon)

```mermaid
classDiagram
    class notion_unsupported_icon {
        [string] $type = "unsupported"
        [string] $original_type
        [object] $raw
        ToRequest()
    }
    `notion_icon` --|> `notion_unsupported_icon`:inherits
```

Stands for an icon of a type that has no class in this module. `original_type` is the name Notion uses for the type, `raw` holds the unchanged answer. The icon can be read, but not sent: `ToRequest()` returns `$null`.

## Related Classes

- [notion_icon](../General/00_icon.md)
