class Quote_structure : notion_text_block_structure
{
    Quote_structure() : base()
    {
    }

    Quote_structure($rich_text) : base($rich_text)
    {
    }

    Quote_structure($rich_text, $color) : base($rich_text, $color)
    {
    }

    static [Quote_structure] ConvertFromObject($Value)
    {
        if ($Value -is [Quote_structure])
        {
            return $Value
        }
        $structure = [Quote_structure]::new()
        $structure.SetTextProperties($Value)
        return $structure
    }
}

class notion_quote_block : notion_block
# https://developers.notion.com/reference/block#quote
{
    [notion_blocktype] $type = "quote"
    [Quote_structure] $quote

    notion_quote_block()
    {
        $this.quote = [Quote_structure]::new()
    }

    notion_quote_block($rich_text)
    {
        $this.quote = [Quote_structure]::new($rich_text)
    }

    notion_quote_block( $rich_text, $color)
    {
        $this.quote = [Quote_structure]::new($rich_text, $color)
    }

    static [notion_quote_block] ConvertFromObject($Value)
    {
        $Quote_Obj = [notion_quote_block]::new()
        $Quote_Obj.quote = [Quote_structure]::ConvertFromObject($Value.quote)
        return $Quote_Obj
    }
}
