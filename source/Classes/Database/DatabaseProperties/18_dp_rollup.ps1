class notion_rollup_database_property_structure
# https://developers.notion.com/reference/property-object#rollup
# The definition of a rollup. Its result on a page is a notion_rollup.
{
    # one of notion_rollup_function_type
    [string] $function
    [string] $relation_property_id
    [string] $relation_property_name
    [string] $rollup_property_id
    [string] $rollup_property_name

    notion_rollup_database_property_structure()
    {
    }

    notion_rollup_database_property_structure([string] $relation_property_name, [string] $rollup_property_name, [string] $function)
    {
        $this.relation_property_name = $relation_property_name
        $this.rollup_property_name = $rollup_property_name
        # refuses a function that does not exist
        $this.function = [Enum]::Parse([notion_rollup_function_type], $function)
    }

    # Throws when a part of the definition is missing.
    hidden [void] Check()
    {
        if (-not $this.function)
        {
            throw [System.ArgumentException]::new("The 'function' of the rollup is missing.")
        }
        if (-not $this.relation_property_name -and -not $this.relation_property_id)
        {
            throw [System.ArgumentException]::new("The relation of the rollup is missing: 'relation_property_name' or 'relation_property_id'.")
        }
        if (-not $this.rollup_property_name -and -not $this.rollup_property_id)
        {
            throw [System.ArgumentException]::new("The property of the rollup is missing: 'rollup_property_name' or 'rollup_property_id'.")
        }
    }

    static [notion_rollup_database_property_structure] ConvertFromObject($Value)
    {
        if ($Value -is [notion_rollup_database_property_structure])
        {
            return $Value
        }
        $structure = [notion_rollup_database_property_structure]::new()
        foreach ($name in "function", "relation_property_id", "relation_property_name", "rollup_property_id", "rollup_property_name")
        {
            if ($null -ne $Value.$name)
            {
                $structure.$name = $Value.$name
            }
        }
        return $structure
    }
}

class notion_rollup_database_property : DatabasePropertiesBase
# https://developers.notion.com/reference/property-object#rollup
{
    [notion_rollup_database_property_structure] $rollup

    notion_rollup_database_property() : base("rollup")
    {
        $this.rollup = [notion_rollup_database_property_structure]::new()
    }

    notion_rollup_database_property([string] $relation_property_name, [string] $rollup_property_name, [string] $function) : base("rollup")
    {
        $this.rollup = [notion_rollup_database_property_structure]::new($relation_property_name, $rollup_property_name, $function)
    }

    # The name of the relation and of the property, or the id where there is no name
    [hashtable] ToRequest()
    {
        $this.rollup.Check()
        $request = @{ function = $this.rollup.function }
        foreach ($field in "relation_property", "rollup_property")
        {
            $key = $this.rollup."$($field)_name" ? "$($field)_name" : "$($field)_id"
            $request[$key] = $this.rollup.$key
        }
        return @{ rollup = $request }
    }

    static [notion_rollup_database_property] ConvertFromObject($Value)
    {
        $rollup_obj = [notion_rollup_database_property]::new()
        $rollup_obj.rollup = [notion_rollup_database_property_structure]::ConvertFromObject($Value.rollup)
        $rollup_obj.rollup.Check()
        # A function that Notion returned is kept, also one that is new.
        if (-not $Value.id -and $rollup_obj.rollup.function -notin [Enum]::GetNames([notion_rollup_function_type]))
        {
            throw [System.ArgumentException]::new("Unknown function of a rollup: '$($rollup_obj.rollup.function)'")
        }
        return $rollup_obj
    }
}
