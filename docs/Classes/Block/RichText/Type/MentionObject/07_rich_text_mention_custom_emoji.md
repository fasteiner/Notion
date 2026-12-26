# Rich_text_mention: Custom emoji

[API Reference](https://developers.notion.com/reference/rich-text#mention)

```mermaid
classDiagram
    class rich_text_mention_custom_emoji {
        [custom_emoji_structure] $custom_emoji
        ConvertFromObject()
    }
    `custom_emoji_structure` <.. `rich_text_mention_custom_emoji`:uses
    `rich_text_mention_base` --|> `rich_text_mention_custom_emoji`:inherits
```

An emoji of the workspace within a text. Only its ID is sent. `Get-NotionCustomEmoji` lists the emojis of the workspace.

## Related Classes

- [rich_text_mention](../02_Rich_text_mention.md)
- [Custom emoji](../../../../Emoji/02_custom_emoji.md)
