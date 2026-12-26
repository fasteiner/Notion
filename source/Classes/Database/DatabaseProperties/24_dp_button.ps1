class notion_button_database_property : notion_empty_database_property
# https://developers.notion.com/reference/property-object#button
# Read only: a button property can only be created and configured in Notion.
{
    [hashtable] $button

    notion_button_database_property() : base("button")
    {
        $this.button = @{}
    }

    static [notion_button_database_property] ConvertFromObject($Value)
    {
        return [notion_button_database_property]::new()
    }
}
