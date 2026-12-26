# The options in the definition of a select, multi-select or status property.
# They have a description. The value of a page has none, it uses the base classes.
# https://developers.notion.com/reference/property-object#select-options
#
# description: $null is not sent, Notion keeps what it has. An empty text removes the description.

class notion_option_reader
{
    # A text is the name of the option. Throws for an option that Notion could not identify.
    static [object] Read($Value)
    {
        if ($Value -is [string])
        {
            $Value = @{ name = $Value }
        }
        if (-not $Value.id -and -not $Value.name)
        {
            throw [System.ArgumentException]::new("An option needs an 'id' or a 'name'.")
        }
        return $Value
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
        $Value = [notion_option_reader]::Read($Value)
        $option = [notion_select_option]::new()
        $option.id = $Value.id ?? [NullString]::Value
        $option.name = $Value.name ?? [NullString]::Value
        $option.color = $Value.color
        $option.description = $Value.description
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
        $Value = [notion_option_reader]::Read($Value)
        $option = [notion_multi_select_option]::new()
        $option.id = $Value.id ?? [NullString]::Value
        $option.name = $Value.name ?? [NullString]::Value
        $option.color = $Value.color
        $option.description = $Value.description
        return $option
    }
}

class notion_status_option : notion_status
{
    [object] $description
    # The name of the group: To-do, In progress or Complete. $null: it is not known.
    # A new name moves the option. The list groups of the property is read only, Notion ignores changes there.
    [object] $group
    # The group in Notion, to notice a change
    hidden [object] $read_group

    static [notion_status_option] ConvertFromObject($Value)
    {
        if ($Value -is [notion_status_option])
        {
            return $Value
        }
        $Value = [notion_option_reader]::Read($Value)
        $option = [notion_status_option]::new()
        $option.id = $Value.id ?? [NullString]::Value
        $option.name = $Value.name ?? [NullString]::Value
        $option.color = $Value.color
        $option.description = $Value.description
        $option.group = $Value.group
        $option.read_group = $Value.read_group
        return $option
    }
}
