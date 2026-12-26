class custom_emoji_structure
{
    [string]$id
    [string]$name
    [string]$url

    custom_emoji_structure()
    {
        $this.id = $null
        $this.name = $null
        $this.url = $null
    }

    custom_emoji_structure($id, $name, $url)
    {
        $this.id = $id
        $this.name = $name
        $this.url = $url
    }

    static [custom_emoji_structure] ConvertFromObject($Value)
    {
        return [custom_emoji_structure]::new($Value.id, $Value.name, $Value.url)
    }

}   
class notion_custom_emoji : notion_icon
# https://developers.notion.com/reference/emoji-object#custom-emoji
{
    [string]$type = "custom_emoji"
    [custom_emoji_structure]$custom_emoji

    notion_custom_emoji()
    {
        $this.custom_emoji = $null
    }

    notion_custom_emoji($custom_emoji)
    {
        $this.custom_emoji = [custom_emoji_structure]::ConvertFromObject($custom_emoji)
    }

    notion_custom_emoji($name, $url)
    {
        $this.custom_emoji = [custom_emoji_structure]::new($null, $name, $url)
    }

    notion_custom_emoji($id, $name, $url)
    {
        $this.custom_emoji = [custom_emoji_structure]::new($id, $name, $url)
    }

    static [notion_custom_emoji] ConvertFromObject($Value)
    {
        if ($null -eq $Value)
        {
            return $null
        }
        if ($Value -is [notion_custom_emoji])
        {
            return $Value
        }
        $custom_emojiObj = [notion_custom_emoji]::new()
        # an icon wraps the emoji in "custom_emoji", the list of custom emojis returns it directly
        $custom_emojiObj.custom_emoji = [custom_emoji_structure]::ConvertFromObject(($Value.custom_emoji ?? $Value))
        return $custom_emojiObj
    }

    [object] ToRequest()
    {
        # Notion only takes the id
        return [ordered]@{
            type         = "custom_emoji"
            custom_emoji = @{ id = $this.custom_emoji.id }
        }
    }
}
