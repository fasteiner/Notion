class notion_multi_select_item
# https://developers.notion.com/reference/property-object#multi-select
# If the type of a page property value is "multi_select", then the property value contains a "multi_select" array.
{
    # $null when it was not given: Notion keeps or chooses the color
    [Nullable[notion_property_color]] $color
    [string] $id
    [string] $name

    notion_multi_select_item() 
    {
    }

    notion_multi_select_item([notion_property_color]$color, $name)
    {
        $this.color = $color
        $this.name = $name ?? [NullString]::Value
    }

    notion_multi_select_item($id, $color, $name)
    {
        $this.color = $color
        $this.id = $id ?? [NullString]::Value
        $this.name = $name ?? [NullString]::Value
    }

    static [notion_multi_select_item] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_multi_select_item])
        {
            return $Value
        }
        if ($Value -is [string])
        {
            $option = [notion_multi_select_item]::new()
            $option.name = $Value
            return $option
        }
        return [notion_multi_select_item]::new($Value.id, $Value.color, $Value.name)
    }
}
