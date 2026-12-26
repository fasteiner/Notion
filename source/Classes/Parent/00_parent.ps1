class notion_parent
{
    #https://developers.notion.com/reference/parent-object
    [notion_parent_type]$type

    notion_parent()
    {
    }

    notion_parent([notion_parent_type]$type)
    {
        $this.type = $type
    }

    # The parent as the API takes it: the type and its id, without what Notion only returns
    [hashtable] ToRequest()
    {
        $field = [string]$this.type
        return @{ type = $field; $field = $this.$field }
    }

    static [notion_parent] Create([notion_parent_type]$type, [string]$id)
    {
        $parent = $null
        switch ($type)
        {
            "database_id"
            {
                $parent = [notion_database_parent]::new($id) 
            }
            "data_source_id"
            {
                $parent = [notion_data_source_parent]::new($id)
            }
            "page_id"
            {
                $parent = [notion_page_parent]::new($id) 
            }
            "workspace"
            {
                $parent = [notion_workspace_parent]::new() 
            }
            "block_id"
            {
                $parent = [notion_block_parent]::new($id) 
            }
            default
            {
                throw [System.ArgumentException]::new("Unknown parent type '$type'. Known types: database_id, data_source_id, page_id, block_id, workspace")
            }
        }
        return $parent
    }

    static [notion_parent] ConvertFromObject($Value)
    {
        # A partial page (only object and id) comes without a parent
        if ($null -eq $Value)
        {
            return $null
        }
        if ($Value -is [notion_parent])
        {
            return $Value
        }
        # A page, database, data source or block is the parent itself
        if ($Value.object -in "page", "database", "data_source", "block" -and $Value.id)
        {
            return [notion_parent]::Create("$($Value.object)_id", $Value.id)
        }
        $parent_obj = $null
        switch ($Value.type)
        {
            "database_id"
            {
                $parent_obj = [notion_database_parent]::ConvertFromObject($Value)
            }
            "data_source_id"
            {
                $parent_obj = [notion_data_source_parent]::ConvertFromObject($Value)
            }
            "page_id"
            {
                $parent_obj = [notion_page_parent]::ConvertFromObject($Value)
            }
            "workspace"
            {
                $parent_obj = [notion_workspace_parent]::ConvertFromObject($Value)
            }
            "block_id"
            {
                $parent_obj = [notion_block_parent]::ConvertFromObject($Value)
            }
            default
            {
                throw [System.ArgumentException]::new("Unknown parent type '$($Value.type)'. Known types: database_id, data_source_id, page_id, block_id, workspace")
            }
        }
        return $parent_obj
    }
}
