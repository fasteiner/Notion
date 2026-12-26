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
        $this.color = [Enum]::Parse([notion_color], $color)
        $this.id = $id
        $this.name = $name
    }

    static [notion_select] ConvertFromObject($Value)
    {
        if ($null -eq $Value)
        {
            # nothing is chosen
            return $null
        }
        return [notion_select]::new(($Value.color ?? "default"), $Value.id, $Value.name)
    }
}
