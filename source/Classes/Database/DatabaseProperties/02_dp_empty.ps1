# The types without a configuration: Notion returns and takes an empty object.
# https://developers.notion.com/reference/property-object
class notion_empty_database_property : DatabasePropertiesBase
{
    notion_empty_database_property([string]$type) : base($type)
    {
    }

    [hashtable] ToRequest()
    {
        return @{ $this.type = @{} }
    }
}

class notion_checkbox_database_property : notion_empty_database_property
{
    [hashtable] $checkbox = @{}

    notion_checkbox_database_property() : base("checkbox") { }

    static [notion_checkbox_database_property] ConvertFromObject($Value) { return [notion_checkbox_database_property]::new() }
}

class notion_created_by_database_property : notion_empty_database_property
{
    [hashtable] $created_by = @{}

    notion_created_by_database_property() : base("created_by") { }

    static [notion_created_by_database_property] ConvertFromObject($Value) { return [notion_created_by_database_property]::new() }
}

class notion_created_time_database_property : notion_empty_database_property
{
    [hashtable] $created_time = @{}

    notion_created_time_database_property() : base("created_time") { }

    static [notion_created_time_database_property] ConvertFromObject($Value) { return [notion_created_time_database_property]::new() }
}

class notion_date_database_property : notion_empty_database_property
{
    [hashtable] $date = @{}

    notion_date_database_property() : base("date") { }

    static [notion_date_database_property] ConvertFromObject($Value) { return [notion_date_database_property]::new() }
}

class notion_email_database_property : notion_empty_database_property
{
    [hashtable] $email = @{}

    notion_email_database_property() : base("email") { }

    static [notion_email_database_property] ConvertFromObject($Value) { return [notion_email_database_property]::new() }
}

class notion_files_database_property : notion_empty_database_property
{
    [hashtable] $files = @{}

    notion_files_database_property() : base("files") { }

    static [notion_files_database_property] ConvertFromObject($Value) { return [notion_files_database_property]::new() }
}

class notion_last_edited_by_database_property : notion_empty_database_property
{
    [hashtable] $last_edited_by = @{}

    notion_last_edited_by_database_property() : base("last_edited_by") { }

    static [notion_last_edited_by_database_property] ConvertFromObject($Value) { return [notion_last_edited_by_database_property]::new() }
}

class notion_last_edited_time_database_property : notion_empty_database_property
{
    [hashtable] $last_edited_time = @{}

    notion_last_edited_time_database_property() : base("last_edited_time") { }

    static [notion_last_edited_time_database_property] ConvertFromObject($Value) { return [notion_last_edited_time_database_property]::new() }
}

class notion_people_database_property : notion_empty_database_property
{
    [hashtable] $people = @{}

    notion_people_database_property() : base("people") { }

    static [notion_people_database_property] ConvertFromObject($Value) { return [notion_people_database_property]::new() }
}

class notion_phone_number_database_property : notion_empty_database_property
{
    [hashtable] $phone_number = @{}

    notion_phone_number_database_property() : base("phone_number") { }

    static [notion_phone_number_database_property] ConvertFromObject($Value) { return [notion_phone_number_database_property]::new() }
}

class notion_rich_text_database_property : notion_empty_database_property
{
    [hashtable] $rich_text = @{}

    notion_rich_text_database_property() : base("rich_text") { }

    static [notion_rich_text_database_property] ConvertFromObject($Value) { return [notion_rich_text_database_property]::new() }
}

class notion_title_database_property : notion_empty_database_property
{
    [hashtable] $title = @{}

    notion_title_database_property() : base("title") { }

    static [notion_title_database_property] ConvertFromObject($Value) { return [notion_title_database_property]::new() }
}

class notion_url_database_property : notion_empty_database_property
{
    [hashtable] $url = @{}

    notion_url_database_property() : base("url") { }

    static [notion_url_database_property] ConvertFromObject($Value) { return [notion_url_database_property]::new() }
}
