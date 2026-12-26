class notion_select
# https://developers.notion.com/reference/page-property-values#select
{
    [notion_color] $color
    [string] $id
    [string] $name

    notion_select() 
    {
        $this.color = [notion_color]::default
    }

    notion_select($name)
    {
        $this.color = [notion_color]::default
        $this.name = $name
    }

    notion_select($color, $name)
    {
        $this.color = [Enum]::Parse([notion_color], $color)
        $this.name = $name
    }


    notion_select ($color, $id, $name)
    {
        $this.color = $color ?? [notion_color]::default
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
