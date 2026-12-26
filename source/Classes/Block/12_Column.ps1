class column_structure
{
    [notion_block[]] $children = @()
    # The width relative to the other columns, between 0 and 1. $null: all columns have the same width.
    [Nullable[double]] $width_ratio

    column_structure()
    {
    }

    column_structure([object[]] $children)
    {
        $this.children = @($children.ForEach({ [notion_block]::ConvertFromObject($_) }))
    }

    [void] setWidthRatio([double] $width_ratio)
    {
        if ($width_ratio -le 0 -or $width_ratio -ge 1)
        {
            throw [System.ArgumentException]::new("The width of a column must be between 0 and 1, for example 0.25.")
        }
        $this.width_ratio = $width_ratio
    }

    static [column_structure] ConvertFromObject($Value)
    {
        if ($Value -is [column_structure])
        {
            return $Value
        }
        # The API returns an empty object, the content is in the children (GET /blocks/{block_id}/children)
        $structure = ($Value.children) ? [column_structure]::new(@($Value.children)) : [column_structure]::new()
        $structure.width_ratio = $Value.width_ratio
        return $structure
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

    notion_column_block([object[]] $children, [double] $width_ratio)
    {
        $this.column = [column_structure]::new($children)
        $this.column.setWidthRatio($width_ratio)
    }

    static [notion_column_block] ConvertFromObject($Value)
    {
        $Column_Obj = [notion_column_block]::new()
        $Column_Obj.column = [column_structure]::ConvertFromObject($Value.column)
        return $Column_Obj
    }
}
