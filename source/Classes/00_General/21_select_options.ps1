# The options in the definition of a select, multi-select or status property.
# They have a description. The value of a page has none, it uses the base classes.
# https://developers.notion.com/reference/property-object#select-options

class notion_option_reader
{
    # Throws for an option that Notion could not identify
    static [void] Validate($Value)
    {
        if (-not $Value.id -and -not $Value.name)
        {
            throw [System.ArgumentException]::new("An option needs an 'id' or a 'name'.")
        }
    }

    # $null and not an empty text: Notion refuses an empty description
    static [object] ReadDescription($Value)
    {
        return ([string]::IsNullOrEmpty($Value.description)) ? $null : [string] $Value.description
    }
}

class notion_select_option : notion_select
{
    [object] $description

    static [notion_select_option] ConvertFromObject($Value)
    {
        if ($Value -is [notion_select_option])
        {
            return $Value
        }
        [notion_option_reader]::Validate($Value)
        $option = [notion_select_option]::new()
        $option.id = $Value.id ?? [NullString]::Value
        $option.name = $Value.name ?? [NullString]::Value
        $option.color = $Value.color ?? "default"
        $option.description = [notion_option_reader]::ReadDescription($Value)
        return $option
    }
}

class notion_multi_select_option : notion_multi_select_item
{
    [object] $description

    static [notion_multi_select_option] ConvertFromObject($Value)
    {
        if ($Value -is [notion_multi_select_option])
        {
            return $Value
        }
        [notion_option_reader]::Validate($Value)
        $option = [notion_multi_select_option]::new()
        $option.id = $Value.id ?? [NullString]::Value
        $option.name = $Value.name ?? [NullString]::Value
        $option.color = $Value.color ?? "default"
        $option.description = [notion_option_reader]::ReadDescription($Value)
        return $option
    }
}

class notion_status_option : notion_status
{
    [object] $description
    # The name of the group: To-do, In progress or Complete. $null: it is not known.
    [object] $group
    # The group in Notion, to notice a change
    hidden [object] $read_group

    static [notion_status_option] ConvertFromObject($Value)
    {
        if ($Value -is [notion_status_option])
        {
            return $Value
        }
        [notion_option_reader]::Validate($Value)
        $option = [notion_status_option]::new()
        $option.id = $Value.id ?? [NullString]::Value
        $option.name = $Value.name ?? [NullString]::Value
        $option.color = $Value.color ?? "default"
        $option.description = [notion_option_reader]::ReadDescription($Value)
        $option.group = $Value.group
        return $option
    }
}
