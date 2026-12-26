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
        $this.name = $name
    }

    notion_select($color, $name)
    {
        $this.color = $color
        $this.name = $name
    }


    notion_select ($color, $id, $name)
    {
        $this.color = $color
        $this.id = $id ?? [NullString]::Value
        $this.name = $name
    }

    static [notion_select] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_select])
        {
            return $Value
        }
        return [notion_select]::new($Value.color, $Value.id, $Value.name)
    }
}
