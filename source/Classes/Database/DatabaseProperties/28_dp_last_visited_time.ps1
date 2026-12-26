class notion_last_visited_time_database_property : notion_empty_database_property
# https://developers.notion.com/reference/create-a-database
# Read only: the documentation lists the type, but the API refuses to create it.
{
    [hashtable] $last_visited_time = @{}

    notion_last_visited_time_database_property() : base("last_visited_time")
    {
    }

    static [notion_last_visited_time_database_property] ConvertFromObject($Value)
    {
        return [notion_last_visited_time_database_property]::new()
    }
}
