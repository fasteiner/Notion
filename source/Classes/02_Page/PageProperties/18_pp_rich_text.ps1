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

    [bool] CanWrite()
    {
        return -not $this.IsCutOff() -and [PagePropertiesBase]::IsReadable($this.rich_text) -and $this.FitsRequest($this.rich_text)
    }

    hidden [int] CountLimited()
    {
        return [PagePropertiesBase]::CountMentions($this.rich_text)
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
