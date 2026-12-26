class meeting_notes_children
# The ids of the blocks that hold the content
{
    [string] $summary_block_id
    [string] $notes_block_id
    [string] $transcript_block_id
}

class meeting_notes_recording
{
    [string] $start_time
    [string] $end_time
}

class meeting_notes_calendar_event
{
    [string] $start_time
    [string] $end_time
    # The ids of the users
    [string[]] $attendees = @()
    [string] $event_id
}

class meeting_notes_structure
# https://developers.notion.com/reference/block#meeting-notes
{
    [bool] $is_full_page
    [rich_text[]] $title = @()
    # A string and not an enum: Notion may add a status at any time
    [string] $status
    [meeting_notes_children] $children
    [meeting_notes_calendar_event] $calendar_event
    [meeting_notes_recording] $recording

    static [object] ConvertToTimestamp($Value)
    {
        # ConvertFrom-Json turns the timestamps into DateTime objects
        if (-not $Value)
        {
            # Not $null: a [string] field would turn it into an empty text
            return [NullString]::Value
        }
        return ConvertTo-NotionFormattedDateTime -InputDate $Value -fieldName "meeting_notes"
    }

    static [meeting_notes_structure] ConvertFromObject($Value)
    {
        $notes = [meeting_notes_structure]::new()
        $notes.is_full_page = [bool] $Value.is_full_page
        $notes.status = $Value.status ?? [NullString]::Value
        if ($Value.title)
        {
            $notes.title = [rich_text]::ConvertFromObjects($Value.title)
        }
        if ($Value.children)
        {
            $notes.children = [meeting_notes_children]::new()
            $notes.children.summary_block_id = $Value.children.summary_block_id ?? [NullString]::Value
            $notes.children.notes_block_id = $Value.children.notes_block_id ?? [NullString]::Value
            $notes.children.transcript_block_id = $Value.children.transcript_block_id ?? [NullString]::Value
        }
        if ($Value.calendar_event)
        {
            $notes.calendar_event = [meeting_notes_calendar_event]::new()
            $notes.calendar_event.start_time = [meeting_notes_structure]::ConvertToTimestamp($Value.calendar_event.start_time)
            $notes.calendar_event.end_time = [meeting_notes_structure]::ConvertToTimestamp($Value.calendar_event.end_time)
            $notes.calendar_event.attendees = @($Value.calendar_event.attendees).Where({ $_ })
            $notes.calendar_event.event_id = $Value.calendar_event.event_id ?? [NullString]::Value
        }
        if ($Value.recording)
        {
            $notes.recording = [meeting_notes_recording]::new()
            $notes.recording.start_time = [meeting_notes_structure]::ConvertToTimestamp($Value.recording.start_time)
            $notes.recording.end_time = [meeting_notes_structure]::ConvertToTimestamp($Value.recording.end_time)
        }
        return $notes
    }
}

class meeting_notes_block_base : notion_block
# Read only: the API can neither create nor update meeting notes.
# The field "children" of the type holds the ids of blocks. The blocks themselves are in $this.children.
{
    [bool] CanBeCreated()
    {
        return $false
    }

    [notion_block[]] GetChildren()
    {
        return @($this.children).Where({ $null -ne $_ })
    }

    [void] addChild($child)
    {
        $this.children += [notion_block]::ConvertFromObject($child)
        $this.has_children = $true
    }
}

class notion_meeting_notes_block : meeting_notes_block_base
# https://developers.notion.com/reference/block#meeting-notes
{
    [notion_blocktype] $type = "meeting_notes"
    [meeting_notes_structure] $meeting_notes

    static [notion_meeting_notes_block] ConvertFromObject($Value)
    {
        if ($Value -is [notion_meeting_notes_block])
        {
            return $Value
        }
        $notes_obj = [notion_meeting_notes_block]::new()
        $notes_obj.meeting_notes = [meeting_notes_structure]::ConvertFromObject($Value.meeting_notes)
        return $notes_obj
    }
}

class notion_transcription_block : meeting_notes_block_base
# https://developers.notion.com/reference/block#transcription
# The name of the meeting notes in API versions before 2026-03-11, with the same content.
{
    [notion_blocktype] $type = "transcription"
    [meeting_notes_structure] $transcription

    static [notion_transcription_block] ConvertFromObject($Value)
    {
        if ($Value -is [notion_transcription_block])
        {
            return $Value
        }
        $notes_obj = [notion_transcription_block]::new()
        $notes_obj.transcription = [meeting_notes_structure]::ConvertFromObject($Value.transcription)
        return $notes_obj
    }
}
