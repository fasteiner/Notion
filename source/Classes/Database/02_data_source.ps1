class notion_data_source
# https://developers.notion.com/reference/data-source
# A table of a database, with the columns and the pages. Only with the API version $script:NotionDataSourceVersion.
{
    [string] $object = "data_source"
    [string] $id
    [rich_text[]] $title = @()
    [rich_text[]] $description = @()
    [notion_icon] $icon
    [notion_file] $cover
    # The columns, the same classes as in a database
    [notion_databaseproperties] $properties
    # The database, or another data source for some that are synced from outside
    [notion_parent] $parent
    # The parent of the database
    [notion_parent] $database_parent
    [string] $created_time
    [notion_user] $created_by
    [string] $last_edited_time
    [notion_user] $last_edited_by
    [bool] $archived
    [bool] $in_trash
    [bool] $is_inline
    [string] $url
    [string] $public_url
    [string] $database_type
    # Where the data comes from if it is synced from outside, as Notion returns it
    [object] $sync_metadata

    notion_data_source()
    {
        $this.properties = [notion_databaseproperties]::new()
    }

    static [notion_data_source] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_data_source])
        {
            return $Value
        }
        if ($Value.object -ne "data_source")
        {
            throw [System.ArgumentException]::new("The value is not a data source: 'object' is '$($Value.object)'.")
        }
        $source = [notion_data_source]::new()
        $source.id = $Value.id
        $source.title = @(foreach ($text in $Value.title) { [rich_text]::ConvertFromObject($text) })
        $source.description = @(foreach ($text in $Value.description) { [rich_text]::ConvertFromObject($text) })
        $source.icon = [notion_icon]::ConvertFromObject($Value.icon)
        $source.cover = [notion_file]::ConvertFromObject($Value.cover)
        $source.properties = [notion_databaseproperties]::ConvertFromObject($Value.properties)
        [notion_database_relation_base]::SetFromNotion($source.properties)
        $source.parent = [notion_parent]::ConvertFromObject($Value.parent)
        $source.database_parent = [notion_parent]::ConvertFromObject($Value.database_parent)
        foreach ($name in "created_time", "last_edited_time")
        {
            $source.$name = $Value.$name ? (ConvertTo-NotionFormattedDateTime -InputDate $Value.$name -fieldName $name) : [NullString]::Value
        }
        $source.created_by = [notion_user]::ConvertFromObject($Value.created_by)
        $source.last_edited_by = [notion_user]::ConvertFromObject($Value.last_edited_by)
        $source.archived = [bool]$Value.archived
        $source.in_trash = [bool]$Value.in_trash
        $source.is_inline = [bool]$Value.is_inline
        foreach ($name in "url", "public_url", "database_type")
        {
            $source.$name = $Value.$name ?? [NullString]::Value
        }
        $source.sync_metadata = $Value.sync_metadata
        return $source
    }
}
