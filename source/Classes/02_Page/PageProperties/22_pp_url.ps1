class notion_url_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#url
{
    # $null when the property is empty. No type: a [string] would turn $null into "", which the API refuses.
    $url

    notion_url_page_property($url) : base("url")
    {
        $this.url = $url ? [string]$url : $null
    }

    [hashtable] ToRequest()
    {
        return @{ url = $this.url ? $this.url : $null }
    }

    static [notion_url_page_property] ConvertFromObject($Value)
    {
        return [notion_url_page_property]::new($Value.url)
    }
}
