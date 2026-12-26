function New-NotionParagraphBlock
{
    <#
    .SYNOPSIS
        Creates a paragraph block.

    .DESCRIPTION
        Creates the object of a paragraph block. Add-NotionBlock or New-NotionPage sends it to Notion.
        Every parameter is optional, without parameters the block is empty.

    .PARAMETER RichText
        The text: one or more strings or rich text objects (see New-NotionRichText).
        Every object from the pipeline becomes a block of its own.

    .PARAMETER Color
        The color of the text or its background.

    .PARAMETER Children
        The blocks inside this block.

    .EXAMPLE
        New-NotionParagraphBlock -RichText "Hello, Notion!" -Color blue

        Creates a blue paragraph block.

    .EXAMPLE
        "one", "two" | New-NotionParagraphBlock

        Creates two blocks.

    .OUTPUTS
        notion_paragraph_block

    .LINK
        https://developers.notion.com/reference/block#paragraph
    #>
    [Alias('New-NotionTextBlock')]
    [CmdletBinding()]
    [OutputType([notion_paragraph_block])]
    param (
        [Parameter(Position = 0, ValueFromPipeline)]
        [Alias('Text', 'Content')]
        [object[]]$RichText,

        [Parameter(Position = 1)]
        [notion_color]$Color = [notion_color]::default,

        [Parameter()]
        [notion_block[]]$Children
    )

    process
    {
        $block = [notion_paragraph_block]::new($RichText, $Color)
        if ($Children)
        {
            $block.addChildren($Children)
        }
        $block.SetNotGivenParameters($PSBoundParameters)
        $block
    }
}
