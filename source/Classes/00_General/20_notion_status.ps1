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
        # The options of a property are extended with += and a hashtable, too.
        if ($null -ne $name -and $name -isnot [string])
        {
            $this.color = $name.color
            $this.id = $name.id ?? [NullString]::Value
        }
        $this.name = ($name -is [string] ? $name : $name.name) ?? [NullString]::Value
    }

    notion_status($color = [notion_property_color]::default, $name)
    {
        $this.color = $color
        $this.name = $name ?? [NullString]::Value
    }

    notion_status($color = [notion_property_color]::default, $id, $name)
    {
        $this.color = $color
        $this.id = $id ?? [NullString]::Value
        $this.name = $name ?? [NullString]::Value
    }

    static [notion_status] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_status])
        {
            return $Value
        }
        if ($Value -is [string])
        {
            $option = [notion_status]::new()
            $option.name = $Value
            return $option
        }
        return [notion_status]::new($Value.color, $Value.id, $Value.name)
    }
}
