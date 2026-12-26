# Rich_Text: Mention: Date

[API Reference](https://developers.notion.com/reference/rich-text#mention)

```mermaid
classDiagram
    class notion_date_page_property_structure {
        $start
        $end
        $time_zone
        ConvertFromObject()
    }

    class rich_text_mention_date {
        [notion_date_page_property_structure] $date
        ConvertFromObject()
    }
    `rich_text_mention_base` --|> `rich_text_mention_date`:inherits
```
