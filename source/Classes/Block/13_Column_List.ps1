class column_list_structure
{
    [notion_column_block[]] $children = @()

    column_list_structure()
    {
    }

    column_list_structure([object[]] $children)
    {
        foreach ($child in $children)
        {
            $this.add($child)
        }
    }

    [void] add($column)
    {
        $block = [notion_block]::ConvertFromObject($column)
        if ($block -isnot [notion_column_block])
        {
            throw [System.ArgumentException]::new("A column list can only contain column blocks. Create them with New-NotionColumnBlock.")
        }
        $this.children += $block
    }

    static [column_list_structure] ConvertFromObject($Value)
    {
        if ($Value -is [column_list_structure])
        {
            return $Value
        }
        # The API returns an empty object, the columns are in the children (GET /blocks/{block_id}/children)
        if ($Value.children)
        {
            return [column_list_structure]::new(@($Value.children))
        }
        return [column_list_structure]::new()
    }
}

class notion_column_list_block : notion_block
# https://developers.notion.com/reference/block#column-list-and-column
{
    [notion_blocktype] $type = "column_list"
    [column_list_structure] $column_list = [column_list_structure]::new()

    notion_column_list_block()
    {
    }

    notion_column_list_block([object[]] $columns)
    {
        $this.column_list = [column_list_structure]::new($columns)
    }

    add($column)
    {
        $this.column_list.add($column)
    }

    static [notion_column_list_block] ConvertFromObject($Value)
    {
        $column_list_obj = [notion_column_list_block]::new()
        $column_list_obj.column_list = [column_list_structure]::ConvertFromObject($Value.column_list)
        return $column_list_obj
    }
}
