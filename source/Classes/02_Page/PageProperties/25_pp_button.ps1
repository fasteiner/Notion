class notion_button_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#button
# Read only: the API neither exposes the actions of a button nor presses it.
{
    [hashtable] $button = @{}

    notion_button_page_property() : base("button")
    {
    }

    static [notion_button_page_property] ConvertFromObject($Value)
    {
        return [notion_button_page_property]::new()
    }
}
