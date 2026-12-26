class notion_rich_text_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#rich-text
{
    [rich_text[]] $rich_text
    
    notion_rich_text_page_property([object[]]$text) : base("rich_text")
    {
        $this.rich_text = $text ? [rich_text]::ConvertFromObjects($text) : @()
    }

    add($text)
    {
        $this.rich_text += [rich_text_text]::new($text)
    }

    # $false when a piece could not be read, such as an unknown kind of mention
    [bool] CanWrite()
    {
        return -not ($this.rich_text | Where-Object { $null -eq $_ -or $null -eq $_.([string]$_.type) }) -and $this.FitsRequest($this.rich_text)
    }

    [hashtable] ToRequest()
    {
        return @{ rich_text = [PagePropertiesBase]::GetTextRequest($this.rich_text) }
    }

    static [notion_rich_text_page_property] ConvertFromObject($Value)
    {
        return [notion_rich_text_page_property]::new($Value.rich_text)
    }
}
