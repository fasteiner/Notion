# Block: Meeting notes

[API Reference](https://developers.notion.com/reference/block#meeting-notes)

```mermaid
classDiagram
    class meeting_notes_children {
        [string] $summary_block_id
        [string] $notes_block_id
        [string] $transcript_block_id
    }
    class meeting_notes_recording {
        [string] $start_time
        [string] $end_time
    }
    class meeting_notes_calendar_event {
        [string] $start_time
        [string] $end_time
        [string[]] $attendees = @()
        [string] $event_id
    }
    class meeting_notes_structure {
        [bool] $is_full_page
        [rich_text[]] $title = @()
        [string] $status
        [meeting_notes_children] $children
        [meeting_notes_calendar_event] $calendar_event
        [meeting_notes_recording] $recording
        ConvertToTimestamp()
        ConvertFromObject()
    }
    class meeting_notes_block_base {
        CanBeCreated()
        GetChildren()
        addChild()
    }
    class notion_meeting_notes_block {
        [notion_blocktype] $type = "meeting_notes"
        [meeting_notes_structure] $meeting_notes
        ConvertFromObject()
    }
    class notion_transcription_block {
        [notion_blocktype] $type = "transcription"
        [meeting_notes_structure] $transcription
        ConvertFromObject()
    }
    `rich_text` <.. `meeting_notes_structure`:uses
    `meeting_notes_children` <.. `meeting_notes_structure`:uses
    `meeting_notes_calendar_event` <.. `meeting_notes_structure`:uses
    `meeting_notes_recording` <.. `meeting_notes_structure`:uses
    `notion_block` --|> `meeting_notes_block_base`:inherits
    `meeting_notes_structure` <.. `notion_meeting_notes_block`:uses
    `meeting_notes_block_base` --|> `notion_meeting_notes_block`:inherits
    `meeting_notes_structure` <.. `notion_transcription_block`:uses
    `meeting_notes_block_base` --|> `notion_transcription_block`:inherits
```

The notes of a meeting that Notion made with AI. The API can only read them.

`transcription` is the name of `meeting_notes` in API versions before 2026-03-11, so it is the one this module gets by default. The content is the same.

`children` of the structure holds the IDs of the blocks with the summary, the notes and the transcript. `Get-NotionBlockChildren` reads their content.

## Related Classes

- [notion_block](./04_Block.md)
- [rich_text](./RichText/01_Rich_Text.md)
