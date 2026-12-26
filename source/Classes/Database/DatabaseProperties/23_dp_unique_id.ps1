class notion_unique_id_database_property_structure
{
    [string] $prefix

    notion_unique_id_database_property_structure()
    {
        $this.prefix = $null
    }

    notion_unique_id_database_property_structure([string] $prefix)
    {
        $this.prefix = $prefix
    }

    static [notion_unique_id_database_property_structure] ConvertFromObject($Value)
    {
        if (-not $Value)
        {
            throw [System.ArgumentNullException]::new("Value cannot be null.")
        }
        if ($Value -is [notion_unique_id_database_property_structure])
        {
            return $Value
        }
        $notion_unique_id_database_property_structure_obj = [notion_unique_id_database_property_structure]::new()
        $notion_unique_id_database_property_structure_obj.prefix = $Value.prefix ?? [NullString]::Value
        return $notion_unique_id_database_property_structure_obj
    }
}



class notion_unique_id_database_property : DatabasePropertiesBase
{
    # $null: nobody gave a prefix, so Notion keeps what it has. An empty prefix that was given is sent.
    [notion_unique_id_database_property_structure] $unique_id
    
    notion_unique_id_database_property() : base("unique_id")
    {
        $this.unique_id = [notion_unique_id_database_property_structure]::new()
    }
    
    notion_unique_id_database_property([string]$prefix) : base("unique_id")
    {
        $this.unique_id = [notion_unique_id_database_property_structure]::new($prefix)
    }

    [hashtable] ToRequest()
    {
        if ($null -eq $this.unique_id)
        {
            return @{ unique_id = @{} }
        }
        return @{ unique_id = @{ prefix = $this.unique_id.prefix ? $this.unique_id.prefix : $null } }
    }

    static [notion_unique_id_database_property] ConvertFromObject($Value)
    {
        if (-not $Value)
        {
            throw [System.ArgumentNullException]::new("Value cannot be null.")
        }
        if ($Value -is [notion_unique_id_database_property])
        {
            return $Value
        }
        $unique_id_obj = [notion_unique_id_database_property]::new()
        $unique_id_obj.unique_id = [notion_unique_id_database_property_structure]::ConvertFromObject($Value.unique_id)
        return $unique_id_obj
    }
}
