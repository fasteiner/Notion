class paragraph_structure : notion_text_block_structure
{
    # Only allowed when the paragraph is a tab, a direct child of a tab block
    [notion_icon] $icon

    paragraph_structure() : base()
    {
    }

    paragraph_structure($rich_text) : base($rich_text)
    {
    }

    paragraph_structure($rich_text, $color) : base($rich_text, $color)
    {
    }

    static [paragraph_structure] ConvertFromObject($Value)
    {
        if ($Value -is [paragraph_structure])
        {
            return $Value
        }
        $structure = [paragraph_structure]::new()
        $structure.SetTextProperties($Value)
        $structure.icon = [notion_icon]::ConvertFromObject($Value.icon)
        return $structure
    }
}

class notion_paragraph_block : notion_block
# https://developers.notion.com/reference/block#paragraph
{
    [notion_blocktype] $type = "paragraph"
    [Paragraph_structure] $paragraph

    notion_paragraph_block()
    {
        $this.paragraph = [Paragraph_structure]::new(@())
    }

    notion_paragraph_block($richtext)
    {
        $this.paragraph = [Paragraph_structure]::new($richtext)
    }

    notion_paragraph_block($richtext, $color)
    {
        $this.paragraph = [Paragraph_structure]::new($richtext, $color)
    }

    [void] addRichText($richtext)
    {
        $this.paragraph.addRichText($richtext)
    }

    static [notion_paragraph_block] ConvertFromObject($Value)
    {
        $Paragraph_Obj = [notion_paragraph_block]::new()
        $Paragraph_Obj.paragraph = [Paragraph_structure]::ConvertFromObject($Value.paragraph)
        return $Paragraph_Obj
    }
}
