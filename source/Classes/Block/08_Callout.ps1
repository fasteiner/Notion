class callout_structure : notion_text_block_structure
{
    # icon: emoji or file
    [notion_icon] $icon

    callout_structure() : base()
    {
    }

    callout_structure($rich_text) : base($rich_text)
    {
    }

    callout_structure($rich_text, $icon, $color) : base($rich_text, $color)
    {
        $this.icon = [notion_icon]::Create($icon)
    }

    static [callout_structure] ConvertFromObject($Value)
    {
        if ($Value -is [callout_structure])
        {
            return $Value
        }
        $structure = [callout_structure]::new()
        $structure.SetTextProperties($Value)
        $structure.icon = [notion_icon]::Create($Value.icon)
        return $structure
    }
}

class notion_callout_block : notion_block
# https://developers.notion.com/reference/block#callout
{
    [notion_blocktype] $type = "callout"
    [callout_structure] $callout

    notion_callout_block()
    {
        $this.callout = [callout_structure]::new()
    }

    notion_callout_block($rich_text)
    {
        $this.callout = [callout_structure]::new($rich_text)
    }

    notion_callout_block($rich_text, $icon, $color)
    {
        $this.callout = [callout_structure]::new($rich_text, $icon, $color)
    }


    static [notion_callout_block] ConvertFromObject($Value)
    {
        $callout_Obj = [notion_callout_block]::new()
        $callout_Obj.callout = [callout_structure]::ConvertFromObject($Value.callout)
        return $callout_Obj
    }
}
