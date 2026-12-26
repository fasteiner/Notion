# Emoji: Native icon

[API Reference](https://developers.notion.com/reference/emoji-and-icon#icon)

```mermaid
classDiagram
    class native_icon_structure {
        [string]$name
        [string]$color = "gray"
        ConvertFromObject()
    }
    class notion_native_icon {
        [string]$type = "icon"
        [native_icon_structure]$icon
        ConvertFromObject()
    }

    `native_icon_structure` <.. `notion_native_icon`:uses
    `notion_icon` --|> `notion_native_icon`:inherits
```

Notion's own icons, as the "Icons" tab of the icon picker shows them.
