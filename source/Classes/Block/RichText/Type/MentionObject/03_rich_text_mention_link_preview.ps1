class rich_text_mention_link_preview : rich_text_mention_base
# https://developers.notion.com/reference/rich-text#mention
{
    [link_preview_structure] $link_preview

    rich_text_mention_link_preview() : base("link_preview")
    {
    }

    rich_text_mention_link_preview([link_preview_structure] $link_preview) : base("link_preview")
    {
        $this.link_preview = $link_preview
    }

    rich_text_mention_link_preview([string] $url) : base("link_preview")
    {
        $this.link_preview = [link_preview_structure]::new($url)
    }

    # Expects the content of the mention: { "url": "https://..." }
    static [rich_text_mention_link_preview] ConvertFromObject($Value)
    {
        return [rich_text_mention_link_preview]::new([link_preview_structure]::ConvertFromObject($Value))
    }

    hidden [string] GetUrl()
    {
        return $this.link_preview.url
    }
}
