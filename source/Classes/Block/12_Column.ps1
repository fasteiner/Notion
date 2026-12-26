class column_structure
{
    [notion_block[]] $children = @()
    # Share of the width of the column list, between 0 and 1
    [nullable[double]] $width_ratio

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
        # The API returns no children here, they have to be read (GET /blocks/{block_id}/children)
        $structure = [column_structure]::new(@($Value.children).Where({ $null -ne $_ }))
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

    [PSCustomObject] ToRequest()
    {
        $request = ([notion_block]$this).ToRequest()
        if (-not $request.column.children -and $this.GetChildren().Count -gt 0)
        {
            # A column needs content, also if the API cannot create any of its blocks
            $request.column | Add-Member -MemberType NoteProperty -Name "children" -Value @([notion_paragraph_block]::new().ToRequest())
        }
        return $request
    }

    static [notion_column_block] ConvertFromObject($Value)
    {
        $Column_Obj = [notion_column_block]::new()
        $Column_Obj.column = [column_structure]::ConvertFromObject($Value.column)
        return $Column_Obj
    }
}
