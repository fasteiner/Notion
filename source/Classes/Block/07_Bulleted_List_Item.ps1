class bulleted_list_item_structure : notion_text_block_structure
{
    bulleted_list_item_structure() : base()
    {
    }

    bulleted_list_item_structure($rich_text) : base($rich_text)
    {
    }

    bulleted_list_item_structure($rich_text, $color) : base($rich_text, $color)
    {
    }

    static [bulleted_list_item_structure] ConvertFromObject($Value)
    {
        if ($Value -is [bulleted_list_item_structure])
        {
            return $Value
        }
        $structure = [bulleted_list_item_structure]::new()
        $structure.SetTextProperties($Value)
        return $structure
    }
}

class notion_bulleted_list_item_block : notion_block
# https://developers.notion.com/reference/block#bulleted-list-item
{
    [notion_blocktype] $type = "bulleted_list_item"
    [bulleted_list_item_structure] $bulleted_list_item

    notion_bulleted_list_item_block()
    {
        $this.bulleted_list_item = [bulleted_list_item_structure]::new()
    }

    notion_bulleted_list_item_block($rich_text)
    {
        $this.bulleted_list_item = [bulleted_list_item_structure]::new($rich_text)
    }

    notion_bulleted_list_item_block($rich_text, $color)
    {
        $this.bulleted_list_item = [bulleted_list_item_structure]::new($rich_text, $color)
    }

    static [notion_bulleted_list_item_block] ConvertFromObject($Value)
    {
        $bulleted_list_item_obj = [notion_bulleted_list_item_block]::new()
        $bulleted_list_item_obj.bulleted_list_item = [bulleted_list_item_structure]::ConvertFromObject($Value.bulleted_list_item)
        return $bulleted_list_item_obj
    }
}
