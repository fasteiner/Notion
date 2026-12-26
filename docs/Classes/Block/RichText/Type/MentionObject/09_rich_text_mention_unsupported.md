# Rich_text_mention: Unsupported

[API Reference](https://developers.notion.com/reference/rich-text#mention)

```mermaid
classDiagram
    class rich_text_mention_unsupported {
        [string] $original_type
        [object] $raw
    }
    `rich_text_mention_base` --|> `rich_text_mention_unsupported`:inherits
```

Stands for a mention of a type that has no class in this module. `original_type` is the name Notion uses for the type, `raw` holds the unchanged mention.

## Related Classes

- [rich_text_mention](../02_Rich_text_mention.md)
