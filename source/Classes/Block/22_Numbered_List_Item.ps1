class numbered_list_item_structure : notion_text_block_structure
{
    # Read only, and only present on the first item of a list. $null: the list starts at 1.
    [Nullable[int]] $list_start_index
    # Read only: numbers, letters or roman
    [object] $list_format

    numbered_list_item_structure() : base()
    {
    }

    numbered_list_item_structure($rich_text) : base($rich_text)
    {
    }

    numbered_list_item_structure($rich_text, $color) : base($rich_text, $color)
    {
    }

    static [numbered_list_item_structure] ConvertFromObject($Value)
    {
        if ($Value -is [numbered_list_item_structure])
        {
            return $Value
        }
        $structure = [numbered_list_item_structure]::new()
        $structure.SetTextProperties($Value)
        $structure.list_start_index = $Value.list_start_index
        $structure.list_format = $Value.list_format
        return $structure
    }
}

class notion_numbered_list_item_block : notion_block
# https://developers.notion.com/reference/block#numbered-list-item
{
    [notion_blocktype] $type = "numbered_list_item"
    [numbered_list_item_structure] $numbered_list_item

    notion_numbered_list_item_block()
    {
        $this.numbered_list_item = [numbered_list_item_structure]::new()
    }

    notion_numbered_list_item_block($rich_text)
    {
        $this.numbered_list_item = [numbered_list_item_structure]::new($rich_text)
    }

    notion_numbered_list_item_block($rich_text, $color)
    {
        $this.numbered_list_item = [numbered_list_item_structure]::new($rich_text, $color)
    }

    [PSCustomObject] ToRequest()
    {
        $request = ([notion_block]$this).ToRequest()
        # Notion refuses both fields in requests
        $request.numbered_list_item.PSObject.Properties.Remove("list_start_index")
        $request.numbered_list_item.PSObject.Properties.Remove("list_format")
        return $request
    }

    static [notion_numbered_list_item_block] ConvertFromObject($Value)
    {
        $numbered_list_item_Obj = [notion_numbered_list_item_block]::new()
        $numbered_list_item_Obj.numbered_list_item = [numbered_list_item_structure]::ConvertFromObject($Value.numbered_list_item)
        return $numbered_list_item_Obj
    }
}
