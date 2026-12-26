class notion_select_page_property : PagePropertiesBase {
    # https://developers.notion.com/reference/page-property-values#select
    # $null when the property is empty
    [notion_select] $select

    notion_select_page_property() : base("select")
    {
        $this.select = [notion_select]::new()
    }

    notion_select_page_property($color, $id, $name) : base("select")
    {
        $this.select = [notion_select]::new($color, $id, $name)
    }

    [hashtable] ToRequest()
    {
        return @{ select = [PagePropertiesBase]::GetOptionRequest($this.select) }
    }

    static [notion_select_page_property] ConvertFromObject($Value)
    {
        $select_obj = [notion_select_page_property]::new()
        $select_obj.select = [notion_select]::ConvertFromObject($Value.select)
        return $select_obj
    }
}
