# Rich_text_mention: Link mention

[API Reference](https://developers.notion.com/reference/rich-text#mention)

```mermaid
classDiagram
    class rich_text_mention_link_mention {
        [object] $link_mention
        ConvertFromObject()
    }
    `rich_text_mention_base` --|> `rich_text_mention_link_mention`:inherits
```

A link that Notion shows with its title and icon. `link_mention` has the fields as the API returns them, for example `href`, `title` and `icon_url`.

The API does not take this mention in a request.

## Related Classes

- [rich_text_mention](../02_Rich_text_mention.md)
