# User: Bot

[API Reference](https://developers.notion.com/reference/user#bots)

```mermaid
classDiagram
    class notion_bot_user {
        [object] $bot
        ConvertFromObject()
    }
    `notion_user` --|> `notion_bot_user`:inherits
```

## Remarks

The owner and the name of the workspace are in `$user.bot.owner` and `$user.bot.workspace_name`. For
many bots Notion returns an empty object there.

## Related Classes

- [notion_user](./01_user.md)
- [notion_people_user](./02_people.md)
