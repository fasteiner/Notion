class notion_text_block_structure
# Common base of the block types that consist of rich text, a color and children:
# bulleted_list_item, callout, numbered_list_item, paragraph, quote, to_do, toggle
{
    [rich_text[]] $rich_text = @()
    [notion_color] $color = "default"
    [notion_block[]] $children = @()

    notion_text_block_structure()
    {
    }

    notion_text_block_structure($rich_text)
    {
        $this.addRichText($rich_text)
    }

    notion_text_block_structure($rich_text, $color)
    {
        $this.addRichText($rich_text)
        $this.setColor($color)
    }

    [void] addRichText($rich_text)
    {
        # @() and the filter keep empty input empty instead of adding $null
        $this.rich_text += @([rich_text]::ConvertFromObjects($rich_text)).Where({ $null -ne $_ })
    }

    [void] setColor($color)
    {
        $this.color = [Enum]::Parse([notion_color], ($color ?? "default"))
    }

    # Fills the common fields. Derived classes call this in ConvertFromObject and add their own fields.
    hidden [void] SetTextProperties($Value)
    {
        $this.rich_text = @()
        $this.addRichText($Value.rich_text)
        $this.setColor($Value.color)
        $this.children = @(foreach ($child in $Value.children)
            {
                [notion_block]::ConvertFromObject($child)
            })
    }
}
