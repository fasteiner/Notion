class notion_title_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#title
{
    [rich_text[]] $title = @()

    notion_title_page_property() : base("title")
    {
    }

    # A text, a rich_text or an array of them
    notion_title_page_property([object]$value) : base("title")
    {
        $this.title = $value ? [rich_text]::ConvertFromObjects($value) : @()
    }

    add($value)
    {
        $this.title += [rich_text_text]::new($value)
    }

    # $false when a piece could not be read, such as an unknown kind of mention
    [bool] CanWrite()
    {
        return -not ($this.title | Where-Object { $null -eq $_ -or $null -eq $_.([string]$_.type) }) -and $this.FitsRequest($this.title)
    }

    [hashtable] ToRequest()
    {
        return @{ title = [PagePropertiesBase]::GetTextRequest($this.title) }
    }

    static [notion_title_page_property] ConvertFromObject($Value)
    {
        return [notion_title_page_property]::new($Value.title)
    }
}
