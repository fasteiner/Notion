class notion_relation_database_property_structure
{
    # https://developers.notion.com/reference/property-object#relation
    # Note: Refer to the Notion changelog for updates: https://developers.notion.com/changelog/releasing-notion-version-2022-06-28

    [string] $synced_property_id
    [string] $synced_property_name

    notion_relation_database_property_structure()
    {
        $this.synced_property_id = $null
        $this.synced_property_name = $null
    }
    
    notion_relation_database_property_structure([string]$synced_property_id, [string]$synced_property_name)
    {
        $this.synced_property_id = $synced_property_id
        $this.synced_property_name = $synced_property_name
    }

    static [notion_relation_database_property_structure] ConvertFromObject($Value)
    {
        return [notion_relation_database_property_structure]::new($Value.synced_property_id, $Value.synced_property_name)
    }
}


class notion_database_relation_base
{
    [string] $database_id
    [notion_database_relation_type] $type

    notion_database_relation_base($type)
    {
        $this.database_id = $null
        $this.type = $type
    }

    notion_database_relation_base([string]$database_id, $type)
    {
        $this.database_id = $database_id
        $this.type = $type
    }

    static [notion_database_relation_base] ConvertFromObject($Value)
    {
        $relation_obj = $null
        if (!$value.type)
        {
            throw [System.ArgumentException]::new("The 'type' of the relation is missing.")
        }
        switch ($Value.type)
        {
            "single_property"
            {
                $relation_obj = [notion_database_single_relation]::ConvertFromObject($Value)
                break
            }
            "dual_property"
            {
                $relation_obj = [notion_database_dual_relation]::ConvertFromObject($Value)
                break
            }
            default
            {
                throw [System.ArgumentException]::new("Unknown relation type: '$($Value.type)'")
            }
        }
        $relation_obj.database_id = $Value.database_id
        $relation_obj.type = $Value.type
        return $relation_obj
    }

}

class notion_database_single_relation : notion_database_relation_base
{
    #TODO: Verify correctness as no documentation is available for this
    [notion_relation_database_property_structure] $single_property

    notion_database_single_relation() : base("single_property")
    {
        $this.single_property = [notion_relation_database_property_structure]::new()
    }

    notion_database_single_relation([notion_relation_database_property_structure]$single_property) : base("single_property")
    {
        $this.single_property = $single_property
    }

    notion_database_single_relation([string]$database_id, [string]$synced_property_id, [string]$synced_property_name) : base($database_id, "single_property")
    {
        $this.single_property = [notion_relation_database_property_structure]::new($synced_property_id, $synced_property_name)
    }

    static [notion_database_single_relation] ConvertFromObject($Value)
    {
        $single_relation_obj = [notion_database_single_relation]::new()
        $single_relation_obj.single_property = [notion_relation_database_property_structure]::ConvertFromObject($Value.single_property)
        return $single_relation_obj
    }
    
}

class notion_database_dual_relation : notion_database_relation_base
{
    [notion_relation_database_property_structure] $dual_property

    notion_database_dual_relation() : base("dual_property")
    {
        $this.dual_property = [notion_relation_database_property_structure]::new()
    }

    notion_database_dual_relation([notion_relation_database_property_structure]$dual_property) : base("dual_property")
    {
        $this.dual_property = $dual_property
    }

    notion_database_dual_relation([string]$database_id, [string]$synced_property_id, [string]$synced_property_name) : base($database_id, "dual_property")
    {
        $this.dual_property = [notion_relation_database_property_structure]::new($synced_property_id, $synced_property_name)
    }

    static [notion_database_dual_relation] ConvertFromObject($Value)
    {
        $dual_relation_obj = [notion_database_dual_relation]::new()
        $dual_relation_obj.dual_property = [notion_relation_database_property_structure]::ConvertFromObject($Value.dual_property)
        return $dual_relation_obj
    }
}


class notion_relation_database_property : DatabasePropertiesBase
# https://developers.notion.com/reference/page-property-values#relation
{
    [notion_database_relation_base] $relation


    notion_relation_database_property($relation) : base("relation")
    {
        if ($relation -eq $null)
        {
            $this.relation = $null
            return
        }
        if ($relation -is [notion_database_relation_base])
        {
            $this.relation = $relation
        }
        else
        {
            $this.relation = [notion_database_relation_base]::ConvertFromObject($relation)
        }
    }

    notion_relation_database_property() : base("relation")
    {
        $this.relation = [notion_database_single_relation]::new()
    }

    notion_relation_database_property([string]$database_id, [notion_database_relation_type] $type, [string]$synced_property_id, [string]$synced_property_name) : base("relation")
    {
        if ($type -eq "single_property")
        {
            $this.relation = [notion_database_single_relation]::new($database_id, $synced_property_id, $synced_property_name)
        }
        elseif ($type -eq "dual_property")
        {
            $this.relation = [notion_database_dual_relation]::new($database_id, $synced_property_id, $synced_property_name)
        }
        else
        {
            throw [System.ArgumentException]::new("Unknown relation type: '$type'")
        }
    }

    [hashtable] ToRequest()
    {
        if (-not $this.relation.database_id)
        {
            throw [System.ArgumentException]::new("The 'database_id' of the relation is missing.")
        }
        $kind = [string]$this.relation.type
        $synced = @{}
        foreach ($field in "synced_property_id", "synced_property_name")
        {
            if ($this.relation.$kind.$field)
            {
                $synced[$field] = $this.relation.$kind.$field
            }
        }
        return @{ relation = @{ database_id = $this.relation.database_id; type = $kind; $kind = $synced } }
    }

    static [notion_relation_database_property] ConvertFromObject($Value)
    {
        if ($Value -is [notion_relation_database_property])
        {
            return $Value
        }
        return [notion_relation_database_property]::new([notion_database_relation_base]::ConvertFromObject($Value.relation))
    }
}
