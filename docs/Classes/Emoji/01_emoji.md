# Emoji

[API Reference](https://developers.notion.com/reference/emoji-and-icon)

```mermaid
classDiagram
    class notion_emoji {
        [string]$type = "emoji"
        [string]$emoji
        ConvertFromObject()
    }
    `notion_icon` --|> `notion_emoji`:inherits
```

It is also possible to use custom emojis in Notion. See the documentation here: [Custom Emoji](./02_custom_emoji.md)
