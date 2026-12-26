class notion_unique_id
# https://developers.notion.com/reference/page-property-values#unique-id
{
    [Nullable[int]] $number
    [string] $prefix

    notion_unique_id()
    {
        $this.number = 0
    }

    notion_unique_id($number)
    {
        $this.number = $number
    }
    
    notion_unique_id($number, $prefix)
    {
        $this.number = $number
        $this.prefix = $prefix ?? [NullString]::Value
    }

    static [notion_unique_id] ConvertFromObject($Value)
    {
        return [notion_unique_id]::new($Value.number, $Value.prefix)
    }
}

class notion_unique_id_page_property : PagePropertiesBase{
    [notion_unique_id] $unique_id

    notion_unique_id_page_property() : base("unique_id")
    {
        $this.unique_id = [notion_unique_id]::new()
    }

    notion_unique_id_page_property($number) : base("unique_id")
    {
        $this.unique_id = [notion_unique_id]::new($number)
    }

    notion_unique_id_page_property($number, $prefix) : base("unique_id")
    {
        $this.unique_id = [notion_unique_id]::new($number, $prefix)
    }

    static [notion_unique_id_page_property] ConvertFromObject($Value)
    {
        return [notion_unique_id_page_property]::new($Value.unique_id.number, $Value.unique_id.prefix)
    }
}
