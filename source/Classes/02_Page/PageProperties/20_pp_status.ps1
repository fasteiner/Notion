class notion_status_page_property : PagePropertiesBase{
    # https://developers.notion.com/reference/page-property-values#status
    # $null when the property is empty
    [notion_status] $status

    notion_status_page_property() : base("status")
    {
        $this.status = [notion_status]::new()
    }

    notion_status_page_property($name) : base("status")
    {
        $this.status = [notion_status]::new($name)
    }
    
    notion_status_page_property($color, $name) : base("status")
    {
        $this.status = [notion_status]::new($color, $name)
    }

    notion_status_page_property($color, $id, $name) : base("status")
    {
        $this.status = [notion_status]::new($color, $id, $name)
    }

    [hashtable] ToRequest()
    {
        return @{ status = [PagePropertiesBase]::GetOptionRequest($this.status) }
    }

    static [notion_status_page_property] ConvertFromObject($Value)
    {
        $status_obj = [notion_status_page_property]::new()
        $status_obj.status = [notion_status]::ConvertFromObject($Value.status)
        return $status_obj
    }
}
