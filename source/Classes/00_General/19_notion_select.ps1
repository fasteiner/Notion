class notion_select
# https://developers.notion.com/reference/page-property-values#select
{
    # $null when it was not given: Notion keeps or chooses the color
    [Nullable[notion_color]] $color
    [string] $id
    [string] $name

    notion_select() 
    {
    }

    notion_select($name)
    {
        # The options of a property are extended with += and a hashtable, too.
        if ($null -ne $name -and $name -isnot [string])
        {
            $this.color = $name.color
            $this.id = $name.id ?? [NullString]::Value
        }
        $this.name = ($name -is [string] ? $name : $name.name) ?? [NullString]::Value
    }

    notion_select($color, $name)
    {
        $this.color = $color
        $this.name = $name ?? [NullString]::Value
    }


    notion_select ($color, $id, $name)
    {
        $this.color = $color
        $this.id = $id ?? [NullString]::Value
        $this.name = $name ?? [NullString]::Value
    }

    static [notion_select] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_select])
        {
            return $Value
        }
        if ($Value -is [string])
        {
            $option = [notion_select]::new()
            $option.name = $Value
            return $option
        }
        return [notion_select]::new($Value.color, $Value.id, $Value.name)
    }
}
