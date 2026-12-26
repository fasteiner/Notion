# Options of a property

[API Reference](https://developers.notion.com/reference/property-object#select-options)

```mermaid
classDiagram
    class notion_select_option {
        [object] $description
        ConvertFromObject()
    }
    class notion_multi_select_option {
        [object] $description
        ConvertFromObject()
    }
    class notion_status_option {
        [object] $description
        [object] $group
        ConvertFromObject()
    }
    `notion_select` --|> `notion_select_option`:inherits
    `notion_multi_select_item` --|> `notion_multi_select_option`:inherits
    `notion_status` --|> `notion_status_option`:inherits
```

The options in the definition of a select, multi-select or status property. The value on a page uses the base classes, which have no description and no group.

- `description`: `$null` is not sent, so Notion keeps what it has. An empty text removes the description.
- `group`, only for a status: To-do, In progress or Complete. A new name moves the option to that group. `$null` means that the group is not known.

## Related Classes

- [notion_select](./19_select.md)
- [notion_multi_select_item](./12_multi_select_item.md)
- [notion_status](./20_status.md)
