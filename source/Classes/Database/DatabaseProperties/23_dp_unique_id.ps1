class notion_unique_id_database_property_structure
{
    [string] $prefix
    # Where the prefix was read or given, null included: only there null removes it in Notion.
    # A table next to the objects, because ConvertTo-Json also writes hidden fields.
    hidden static [System.Runtime.CompilerServices.ConditionalWeakTable[object, object]] $given = [System.Runtime.CompilerServices.ConditionalWeakTable[object, object]]::new()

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
        $names = $Value -is [System.Collections.IDictionary] ? $Value.get_Keys() : $Value.PSObject.Properties.Name
        if ("prefix" -in $names)
        {
            [notion_unique_id_database_property_structure]::given.Add($notion_unique_id_database_property_structure_obj, $true)
        }
        return $notion_unique_id_database_property_structure_obj
    }
}



class notion_unique_id_database_property : DatabasePropertiesBase
{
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
        if ($this.unique_id.prefix)
        {
            return @{ unique_id = @{ prefix = $this.unique_id.prefix } }
        }
        $found = $null
        $wasGiven = [notion_unique_id_database_property_structure]::given.TryGetValue($this.unique_id, [ref]$found)
        return @{ unique_id = $wasGiven ? @{ prefix = $null } : @{} }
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
