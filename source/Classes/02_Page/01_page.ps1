class notion_page
{
    #https://developers.notion.com/reference/page
    [string]     $object = "page"
    [string]     $id
    [string]     $created_time
    [notion_user]       $created_by
    [string]     $last_edited_time
    [notion_user]       $last_edited_by
    [bool]       $archived
    [bool]       $in_trash
    [bool]       $is_locked
    [notion_icon]      $icon
    [notion_file]    $cover
    [notion_pageproperties] $properties = @{}
    [notion_parent]    $parent
    [string]     $url
    [string]     $public_url
    [string]     $request_id

    #Constructors
    notion_page()
    {
        $this.id = [guid]::NewGuid().ToString()
        $this.created_time = [datetime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
    }

    notion_page([string]$title)
    {
        $this.id = [guid]::NewGuid().ToString()
        $this.created_time = [datetime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
        $this.properties.Add("title", [notion_title_page_property]::new($title))
    }


    notion_page([System.Object]$parent, $properties)
    {
        $this.created_time = [datetime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
        if($parent -is [notion_parent])
        {
            $this.parent = $parent
        }
        else
        {
            $this.parent = [notion_parent]::ConvertFromObject($parent)
        }
        $this.properties = $properties -is [notion_pageproperties] ? $properties : [notion_pageproperties]::ConvertFromObject($properties)
    }

    static [notion_page] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_page])
        {
            return $Value
        }
        if ($Value.object -ne "page")
        {
            throw [System.ArgumentException]::new("The value is not a page: 'object' is '$($Value.object)'.")
        }
        $page = [notion_page]::new()
        $page.id = $Value.id
        $page.created_time = $Value.created_time ? (ConvertTo-NotionFormattedDateTime -InputDate $Value.created_time -fieldName "created_time") : $null
        $page.created_by = [notion_user]::ConvertFromObject($Value.created_by)
        $page.last_edited_time = $Value.last_edited_time ? (ConvertTo-NotionFormattedDateTime -InputDate $Value.last_edited_time -fieldName "last_edited_time") : $null
        $page.last_edited_by = [notion_user]::ConvertFromObject($Value.last_edited_by)
        $page.icon = [notion_icon]::ConvertFromObject($Value.icon)
        $page.cover = [notion_file]::ConvertFromObject($Value.cover)
        # https://developers.notion.com/reference/page-property-values#paginated-page-properties
        $page.properties = [notion_pageproperties]::ConvertFromObject($Value.properties)
        $page.parent = $Value.parent ? [notion_parent]::ConvertFromObject($Value.parent) : $null
        $page.url = $Value.url
        $page.public_url = $Value.public_url
        $page.archived = $Value.archived ? $Value.archived : $false
        $page.in_trash = $Value.in_trash ? $Value.in_trash : $false
        $page.is_locked = [bool]$Value.is_locked
        $page.request_id = $Value.request_id ? $Value.request_id : $null
        return $page
    }
}
