class native_icon_structure
{
    [string] $name
    [string] $color

    native_icon_structure([string] $name, [string] $color)
    {
        $this.name = $name
        $this.color = $color
    }
}
class notion_native_icon : notion_icon
# https://developers.notion.com/reference/emoji-and-icon#icon
{
    [string] $type = "icon"
    [native_icon_structure] $icon

    notion_native_icon([string] $name)
    {
        $this.icon = [native_icon_structure]::new($name, "gray")
    }

    notion_native_icon([string] $name, [string] $color)
    {
        $this.icon = [native_icon_structure]::new($name, $color)
    }

    static [notion_native_icon] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_native_icon])
        {
            return $Value
        }
        return [notion_native_icon]::new($Value.icon.name, $Value.icon.color)
    }
}
