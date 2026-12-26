class notion_template
# https://developers.notion.com/reference/list-data-source-templates
# A template of a data source. It is a page as well: Get-NotionPage reads it by its id.
{
    [string] $id
    [string] $name
    [bool] $is_default

    static [notion_template] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_template])
        {
            return $Value
        }
        $template = [notion_template]::new()
        $template.id = $Value.id
        $template.name = $Value.name
        $template.is_default = [bool]$Value.is_default
        return $template
    }
}
