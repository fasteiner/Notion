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
        $option.id = $Value.id
        $option.name = $Value.name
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
        $option.id = $Value.id
        $option.name = $Value.name
        $option.color = $Value.color ?? "default"
        $option.description = [notion_option_reader]::ReadDescription($Value)
        return $option
    }
}

class notion_status_option : notion_status
{
    [object] $description

    static [notion_status_option] ConvertFromObject($Value)
    {
        return [notion_status_option]::Create($Value, $Value.group)
    }

    # $group is the name of the group: To-do, In progress or Complete
    static [notion_status_option] Create($Value, [string] $group)
    {
        if ($Value -is [notion_status_option])
        {
            return $Value
        }
        [notion_option_reader]::Validate($Value)
        $option = $null
        if ($group)
        {
            $option = [notion_status_group_option]::new()
            $option.group = $group
        }
        else
        {
            $option = [notion_status_option]::new()
        }
        $option.id = $Value.id
        $option.name = $Value.name
        $option.color = $Value.color ?? "default"
        $option.description = [notion_option_reader]::ReadDescription($Value)
        return $option
    }
}

# A class of its own, because Notion refuses "group": null
class notion_status_group_option : notion_status_option
{
    [string] $group
}
