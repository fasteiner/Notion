# View

[API Reference](https://developers.notion.com/reference/view)

```mermaid
classDiagram
    class notion_view {
        [string]$object = "view"
        [string]$id
        [notion_parent]$parent
        [string]$data_source_id
        [string]$name
        [string]$type
        [object]$filter
        [object[]]$sorts
        [object]$quick_filters
        [object]$configuration
        [object]$custom_view
        [string]$dashboard_view_id
        [string]$created_time
        [notion_user]$created_by
        [string]$last_edited_time
        [notion_user]$last_edited_by
        [string]$url
        ConvertFromObject($Value) notion_view
    }
    notion_view --> notion_parent
    notion_view --> notion_user
```

`filter`, `sorts`, `quick_filters`, `configuration` and `custom_view` are kept as Notion sends them. They name a property by its id.

Commands: `Get-NotionView`, `New-NotionView`, `Update-NotionView`, `Remove-NotionView`, `Get-NotionViewEntry`.
