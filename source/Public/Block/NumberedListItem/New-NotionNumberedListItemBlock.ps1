function New-NotionNumberedListItemBlock
{
    <#
    .SYNOPSIS
        Creates a numbered list item block.

    .DESCRIPTION
        Creates the object of a numbered list item block. Add-NotionBlock or New-NotionPage sends it to Notion.
        Every parameter is optional, without parameters the block is empty.

    .PARAMETER RichText
        The text: one or more strings or rich text objects (see New-NotionRichText).
        Every object from the pipeline becomes a block of its own.

    .PARAMETER Color
        The color of the text or its background.

    .PARAMETER Children
        The blocks inside this block.

    .EXAMPLE
        New-NotionNumberedListItemBlock -RichText "First step" -Color blue

        Creates a blue numbered list item block.

    .EXAMPLE
        "one", "two" | New-NotionNumberedListItemBlock

        Creates two blocks.

    .OUTPUTS
        notion_numbered_list_item_block

    .LINK
        https://developers.notion.com/reference/block#numbered-list-item
    #>
    [CmdletBinding()]
    [OutputType([notion_numbered_list_item_block])]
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
        $block = [notion_numbered_list_item_block]::new($RichText, $Color)
        if ($Children)
        {
            $block.addChildren($Children)
        }
        $block.SetNotGivenParameters($PSBoundParameters)
        $block
    }
}
