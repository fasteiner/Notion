class notion_status
# https://developers.notion.com/reference/page-property-values#status
{
    # $null when it was not given: Notion keeps or chooses the color
    [Nullable[notion_property_color]] $color
    [string] $id
    [string] $name

    notion_status() 
    {
        $this.id = $null
        $this.name = $null
    }

    notion_status($name) 
    {
        $this.id = $null
        $this.name = $name
    }

    notion_status($color = [notion_property_color]::default, $name)
    {
        $this.color = $color
        $this.name = $name
    }

    notion_status($color = [notion_property_color]::default, $id, $name)
    {
        $this.color = $color
        $this.id = $id ?? [NullString]::Value
        $this.name = $name
    }

    static [notion_status] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_status])
        {
            return $Value
        }
        return [notion_status]::new($Value.color, $Value.id, $Value.name)
    }
}
