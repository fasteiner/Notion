class rich_text_mention_custom_emoji : rich_text_mention_base
# https://developers.notion.com/reference/emoji-object#custom-emoji
{
    [custom_emoji_structure] $custom_emoji

    rich_text_mention_custom_emoji() : base("custom_emoji")
    {
    }

    rich_text_mention_custom_emoji([custom_emoji_structure] $custom_emoji) : base("custom_emoji")
    {
        $this.custom_emoji = $custom_emoji
    }

    # Expects the content of the mention: { "id": "...", "name": "bufo", "url": "https://..." }
    static [rich_text_mention_custom_emoji] ConvertFromObject($Value)
    {
        return [rich_text_mention_custom_emoji]::new([custom_emoji_structure]::ConvertFromObject($Value))
    }

    hidden [PSCustomObject] GetRequestContent()
    {
        return [PSCustomObject]@{ id = $this.custom_emoji.id }
    }
}
