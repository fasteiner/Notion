class native_icon_structure
{
    [string]$name
    # string, so that an icon with a color that is new in Notion can still be read
    [string]$color = "gray"

    native_icon_structure()
    {
    }

    native_icon_structure($name, $color)
    {
        $this.name = $name
        # gray is the default of Notion
        $this.color = [string]::IsNullOrEmpty($color) ? "gray" : $color
    }

    static [native_icon_structure] ConvertFromObject($Value)
    {
        return [native_icon_structure]::new($Value.name, $Value.color)
    }
}
class notion_native_icon : notion_icon
# https://developers.notion.com/reference/emoji-and-icon#icon
{
    [string]$type = "icon"
    [native_icon_structure]$icon

    notion_native_icon()
    {
        $this.icon = [native_icon_structure]::new()
    }

    notion_native_icon($name)
    {
        $this.icon = [native_icon_structure]::new($name, $null)
    }

    notion_native_icon($name, $color)
    {
        $this.icon = [native_icon_structure]::new($name, $color)
    }

    static [notion_native_icon] ConvertFromObject($Value)
    {
        if ($null -eq $Value)
        {
            return $null
        }
        if ($Value -is [notion_native_icon])
        {
            return $Value
        }
        $iconObj = [notion_native_icon]::new()
        $iconObj.icon = [native_icon_structure]::ConvertFromObject($Value.icon)
        return $iconObj
    }

    [object] ToRequest()
    {
        return [ordered]@{
            type = "icon"
            icon = [ordered]@{ name = $this.icon.name; color = $this.icon.color }
        }
    }
}
