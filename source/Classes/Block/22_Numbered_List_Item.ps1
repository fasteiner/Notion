class numbered_list_item_structure : notion_text_block_structure
{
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

    static [notion_numbered_list_item_block] ConvertFromObject($Value)
    {
        $numbered_list_item_Obj = [notion_numbered_list_item_block]::new()
        $numbered_list_item_Obj.numbered_list_item = [numbered_list_item_structure]::ConvertFromObject($Value.numbered_list_item)
        return $numbered_list_item_Obj
    }
}
