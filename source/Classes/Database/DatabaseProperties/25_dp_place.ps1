class notion_place_database_property : notion_empty_database_property
# https://developers.notion.com/reference/property-object#place
{
    [hashtable] $place

    notion_place_database_property() : base("place")
    {
        $this.place = @{}
    }

    static [notion_place_database_property] ConvertFromObject($Value)
    {
        return [notion_place_database_property]::new()
    }
}
