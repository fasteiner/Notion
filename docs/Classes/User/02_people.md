# User: People

[API Reference](https://developers.notion.com/reference/user#people)

```mermaid
classDiagram
    class notion_person {
        [string] $email
        ConvertFromObject()
    }
    class notion_people_user {
        [notion_person] $person
        ConvertFromObject()
    }
    `notion_user` --|> `notion_people_user`:inherits
    `notion_people_user` ..> `notion_person`:uses
```

## Remarks

The mail address is in `$user.person.email`. It is `$null` if the integration may not read mail addresses.

`[notion_user]::ConvertFromObject()` returns a `notion_people_user` for a user of the type `person`. A user of whom Notion
returns only the id, and a group, stay a `notion_user`.

## Related Classes

- [notion_user](01_user.md)
- [notion_bot_user](03_bot.md)
