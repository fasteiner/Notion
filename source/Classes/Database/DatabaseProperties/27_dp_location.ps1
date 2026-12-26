class notion_location_database_property : notion_empty_database_property
# https://developers.notion.com/reference/create-a-database
# Read only: the documentation lists the type, but the API refuses to create it.
{
    [hashtable] $location = @{}

    notion_location_database_property() : base("location")
    {
    }

    static [notion_location_database_property] ConvertFromObject($Value)
    {
        return [notion_location_database_property]::new()
    }
}
