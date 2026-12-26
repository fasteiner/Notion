class notion_comment
#https://developers.notion.com/reference/comment-object
{
    [string]$object = "comment"
    [string]$id
    [notion_parent]$parent
    [string]$discussion_id
    [string]$created_time
    [string]$last_edited_time
    [notion_user]$created_by
    [rich_text[]]$rich_text = @()
    # Files attached to the comment, as Notion returns them: category and file (url, expiry_time)
    [object[]]$attachments = @()
    # The name shown for the author: type (integration, user, custom) and resolved_name
    [object]$display_name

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

    notion_comment([object] $parent, [string] $discussion_id, [string] $created_time, [string] $last_edited_time, [notion_user] $created_by, $rich_text)
    {
        $this.parent = [notion_comment]::ConvertParent($parent)
        $this.discussion_id = $discussion_id
        $this.created_time = $created_time ? $created_time : (Get-Date -Format "yyyy-MM-ddTHH:mm:ss.fffZ" -AsUTC)
        $this.last_edited_time = $last_edited_time ? $last_edited_time : $this.created_time
        $this.created_by = $created_by
        $this.rich_text = [notion_comment]::ConvertRichText($rich_text)
    }

    notion_comment([string] $id, [object] $parent, [string] $discussion_id, [string] $created_time, [string] $last_edited_time, [notion_user] $created_by, $rich_text)
    {
        $this.id = $id
        $this.parent = [notion_comment]::ConvertParent($parent)
        $this.discussion_id = $discussion_id
        $this.created_time = $created_time
        $this.last_edited_time = $last_edited_time
        $this.created_by = $created_by
        $this.rich_text = [notion_comment]::ConvertRichText($rich_text)
    }

    # A comment belongs to a page or a block. Accepts a notion_parent, an API object or a hashtable
    # like @{ page_id = "..." } or @{ block_id = "..." } (with or without type).
    static [notion_parent] ConvertParent($Value)
    {
        if ($null -eq $Value)
        {
            return $null
        }
        if ($Value -is [notion_parent])
        {
            return $Value
        }
        if (-not $Value.type)
        {
            if ($Value.page_id)
            {
                return [notion_page_parent]::new($Value.page_id)
            }
            if ($Value.block_id)
            {
                return [notion_block_parent]::new($Value.block_id)
            }
        }
        return [notion_parent]::ConvertFromObject($Value)
    }

    # Strings, rich text objects or API objects, single or as array (see [rich_text]::ConvertFromObjects)
    static [rich_text[]] ConvertRichText($Value)
    {
        if ($null -eq $Value)
        {
            return @()
        }
        return @([rich_text]::ConvertFromObjects($Value) | Where-Object { $null -ne $_ })
    }

    static [notion_comment] ConvertfromObject($Value)
    {
        if ($null -eq $Value)
        {
            return $null
        }
        $comment = [notion_comment]::new()
        $comment.id = $Value.id
        $comment.parent = [notion_comment]::ConvertParent($Value.parent)
        $comment.discussion_id = $Value.discussion_id
        # "2022-07-15T21:46:00.000Z" -Format "yyyy-MM-ddTHH:mm:ss.fffZ"
        $comment.created_time = $Value.created_time ? (ConvertTo-NotionFormattedDateTime -InputDate $Value.created_time -fieldName "created_time") : $null
        $comment.last_edited_time = $Value.last_edited_time ? (ConvertTo-NotionFormattedDateTime -InputDate $Value.last_edited_time -fieldName "last_edited_time") : $null
        $comment.created_by = ($Value.created_by -is [notion_user]) ? $Value.created_by : ($Value.created_by ? [notion_user]::ConvertFromObject($Value.created_by) : $null)
        $comment.rich_text = [notion_comment]::ConvertRichText($Value.rich_text)
        $comment.attachments = @($Value.attachments | Where-Object { $null -ne $_ })
        $comment.display_name = $Value.display_name
        return $comment
    }
}
