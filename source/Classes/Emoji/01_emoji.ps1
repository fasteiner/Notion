class notion_emoji : notion_icon
# https://developers.notion.com/reference/notion_emoji-object
{
    [string]$type = "emoji"
    [string]$emoji

    notion_emoji()
    {
        $this.emoji = $null
    }

    notion_emoji($emoji)
    {
        $this.emoji = $emoji
    }

    static [notion_emoji] ConvertFromObject($Value)
    {
        if ($Value -is [notion_emoji]) {
            return $Value
        }
        if( $Value -is [string]) {
            return [notion_emoji]::new($Value)
        }
        return [notion_emoji]::new($Value.emoji)
    }

    [object] ToRequest()
    {
        return [ordered]@{ type = "emoji"; emoji = $this.emoji }
    }
}
