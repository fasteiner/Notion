# Comment

[API Reference](https://developers.notion.com/reference/comment-object)

```mermaid
classDiagram
    class notion_comment {
        [string]$object = "comment"
        [string]$id
        [notion_parent]$parent
        [string]$discussion_id
        [string]$created_time
        [string]$last_edited_time
        [notion_user]$created_by
        [rich_text[]]$rich_text
        [object[]]$attachments
        [object]$display_name
        ConvertParent($Value) notion_parent
        ConvertRichText($Value) rich_text[]
        ConvertfromObject($Value) notion_comment
    }
    notion_comment --> notion_parent
    notion_comment --> notion_user
    notion_comment --> rich_text
```

Commands: `Get-NotionComment`, `Add-NotionComment`, `New-NotionComment`, `Update-NotionComment`, `Remove-NotionComment`.
