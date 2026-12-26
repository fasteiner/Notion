class notion_comment
#https://developers.notion.com/reference/comment-object
{
    [string]$object = "comment"
    [string]$id
    [object]$parent
    [string]$discussion_id
    [string]$created_time
    [string]$last_edited_time
    [notion_user]$created_by
    [rich_text[]]$rich_text = @()

    notion_comment()
    {
        $this.id = [guid]::NewGuid().ToString()
        $this.created_time = Get-Date -Format "yyyy-MM-ddTHH:mm:ss.fffZ" -AsUTC
    }
    
    notion_comment([string] $id)
    {
        $this.id = $id
        $this.created_time = Get-Date -Format "yyyy-MM-ddTHH:mm:ss.fffZ" -AsUTC
    }

    static [notion_comment] ConvertfromObject($Value)
    {
        $comment = [notion_comment]::new()
        $comment.id = $Value.id
        $comment.parent = $Value.parent
        $comment.discussion_id = $Value.discussion_id
        # "2022-07-15T21:46:00.000Z" -Format "yyyy-MM-ddTHH:mm:ss.fffZ"
        # the constructor sets the current time, an answer of Notion without a date has none
        $comment.created_time = $null
        if ($Value.created_time)
        {
            $comment.created_time = ConvertTo-NotionFormattedDateTime -InputDate $Value.created_time -fieldName "created_time"
        }
        if ($Value.last_edited_time)
        {
            $comment.last_edited_time = ConvertTo-NotionFormattedDateTime -InputDate $Value.last_edited_time -fieldName "last_edited_time"
        }
        if ($Value.created_by)
        {
            $comment.created_by = [notion_user]::ConvertFromObject($Value.created_by)
        }
        $comment.rich_text = @(@($Value.rich_text).Where({ $null -ne $_ }).ForEach({ [rich_text]::ConvertFromObject($_) }))
        return $comment
    }
}
