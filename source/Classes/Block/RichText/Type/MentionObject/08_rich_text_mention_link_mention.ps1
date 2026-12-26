class rich_text_mention_link_mention : rich_text_mention_base
# A link shown with title and icon. The API returns it, but does not accept it in requests.
{
    # href, title, description, icon_url, ... as returned by the API
    [object] $link_mention

    rich_text_mention_link_mention() : base("link_mention")
    {
    }

    # Expects the content of the mention: { "href": "https://...", "title": "..." }
    static [rich_text_mention_link_mention] ConvertFromObject($Value)
    {
        $mention = [rich_text_mention_link_mention]::new()
        $mention.link_mention = $Value
        return $mention
    }

    hidden [string] GetUrl()
    {
        return $this.link_mention.href
    }
}
