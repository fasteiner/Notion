class notion_title_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#title
{
    [rich_text[]] $title

    notion_title_page_property() : base("title")
    {
        $this.title = @()
    }

    # Constructor
    notion_title_page_property([object]$value) : base("title")
    {
        $this.title = @()
        foreach ($item in $value)
        {
            if ($item -is [rich_text])
            {
                $this.title += $item
            }
            elseif ($item -is [string])
            {
                $this.title += [rich_text_text]::new($item)
            }
            else
            {
                $this.title += [rich_text]::ConvertFromObject($item)
            }
        }
    }

    #Methods
    add($value)
    {
        $this.title += [rich_text_text]::new($value)
    }

    #TODO Array of rich_text?
    static [notion_title_page_property] ConvertFromObject($Value)
    {
        Write-Verbose "[notion_title_page_property]::ConvertFromObject($($Value | ConvertTo-Json -Depth 10))"
        return [notion_title_page_property]::new($Value.title)
    }
}
