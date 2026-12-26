function New-NotionCalloutBlock
{
    <#
    .SYNOPSIS
        Creates a callout block.

    .DESCRIPTION
        Creates the object of a callout block. Add-NotionBlock or New-NotionPage sends it to Notion.
        Every parameter is optional, without parameters the block is empty.

    .PARAMETER RichText
        The text: one or more strings or rich text objects (see New-NotionRichText).
        Every object from the pipeline becomes a block of its own.

    .PARAMETER Icon
        The icon: an emoji, the URL of an image or an icon object.

    .PARAMETER Color
        The color of the text or its background.

    .PARAMETER Children
        The blocks inside this block.

    .EXAMPLE
        New-NotionCalloutBlock -RichText "Remember this" -Color blue

        Creates a blue callout block.

    .EXAMPLE
        "one", "two" | New-NotionCalloutBlock

        Creates two blocks.

    .OUTPUTS
        notion_callout_block

    .LINK
        https://developers.notion.com/reference/block#callout
    #>
    [CmdletBinding()]
    [OutputType([notion_callout_block])]
    param (
        [Parameter(Position = 0, ValueFromPipeline)]
        [Alias('Text', 'Content')]
        [object[]]$RichText,

        [Parameter()]
        [object]$Icon,

        [Parameter()]
        [notion_color]$Color = [notion_color]::default,

        [Parameter()]
        [notion_block[]]$Children
    )

    process
    {
        $block = [notion_callout_block]::new($RichText, $Icon, $Color)
        if ($Children)
        {
            $block.addChildren($Children)
        }
        $block.SetNotGivenParameters($PSBoundParameters)
        $block
    }
}
