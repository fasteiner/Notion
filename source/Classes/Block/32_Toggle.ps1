class Toggle_structure : notion_text_block_structure
{
    Toggle_structure() : base()
    {
    }

    Toggle_structure($rich_text) : base($rich_text)
    {
    }

    Toggle_structure($rich_text, $color) : base($rich_text, $color)
    {
    }

    static [Toggle_structure] ConvertFromObject($Value)
    {
        if ($Value -is [Toggle_structure])
        {
            return $Value
        }
        $structure = [Toggle_structure]::new()
        $structure.SetTextProperties($Value)
        return $structure
    }
}

class notion_toggle_block : notion_block
# https://developers.notion.com/reference/block#toggle-blocks
{
    [notion_blocktype] $type = "toggle"
    [Toggle_structure] $toggle

    notion_toggle_block()
    {
        $this.toggle = [Toggle_structure]::new()
    }

    notion_toggle_block($rich_text)
    {
        $this.toggle = [Toggle_structure]::new($rich_text, "default")
    }

    notion_toggle_block($rich_text, $color)
    {
        $this.toggle = [Toggle_structure]::new($rich_text, $color)
    }

    static [notion_toggle_block] ConvertFromObject($Value)
    {
        $Toggle_Obj = [notion_toggle_block]::new()
        $Toggle_Obj.toggle = [Toggle_structure]::ConvertFromObject($Value.toggle)
        return $Toggle_Obj
    }
}
