function New-NotionQuoteBlock
{
    <#
    .SYNOPSIS
        Creates a quote block.

    .DESCRIPTION
        Creates the object of a quote block. Add-NotionBlock or New-NotionPage sends it to Notion.
        Every parameter is optional, without parameters the block is empty.

    .PARAMETER RichText
        The text: one or more strings or rich text objects (see New-NotionRichText).
        Every object from the pipeline becomes a block of its own.

    .PARAMETER Color
        The color of the text or its background.

    .PARAMETER Children
        The blocks inside this block.

    .EXAMPLE
        New-NotionQuoteBlock -RichText "To be or not to be" -Color blue

        Creates a blue quote block.

    .EXAMPLE
        "one", "two" | New-NotionQuoteBlock

        Creates two blocks.

    .OUTPUTS
        notion_quote_block

    .LINK
        https://developers.notion.com/reference/block#quote
    #>
    [CmdletBinding()]
    [OutputType([notion_quote_block])]
    param (
        [Parameter(Position = 0, ValueFromPipeline)]
        [Alias('Text', 'Content')]
        [object[]]$RichText,

        [Parameter()]
        [notion_color]$Color = [notion_color]::default,

        [Parameter()]
        [notion_block[]]$Children
    )

    process
    {
        $block = [notion_quote_block]::new($RichText, $Color)
        if ($Children)
        {
            $block.addChildren($Children)
        }
        $block.SetNotGivenParameters($PSBoundParameters)
        $block
    }
}
