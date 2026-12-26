class column_structure
{
    [notion_block[]] $children = @()

    column_structure()
    {
    }

    column_structure([object[]] $children)
    {
        $this.children = @($children.ForEach({ [notion_block]::ConvertFromObject($_) }))
    }

    static [column_structure] ConvertFromObject($Value)
    {
        if ($Value -is [column_structure])
        {
            return $Value
        }
        # The API returns an empty object, the content is in the children (GET /blocks/{block_id}/children)
        if ($Value.children)
        {
            return [column_structure]::new(@($Value.children))
        }
        return [column_structure]::new()
    }
}

class notion_column_block : notion_block
# https://developers.notion.com/reference/block#column
{
    [notion_blocktype] $type = "column"
    [column_structure] $column = [column_structure]::new()

    notion_column_block()
    {
    }

    notion_column_block([object[]] $children)
    {
        $this.column = [column_structure]::new($children)
    }

    static [notion_column_block] ConvertFromObject($Value)
    {
        $Column_Obj = [notion_column_block]::new()
        $Column_Obj.column = [column_structure]::ConvertFromObject($Value.column)
        return $Column_Obj
    }
}
