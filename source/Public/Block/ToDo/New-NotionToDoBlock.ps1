function New-NotionToDoBlock
{
    <#
    .SYNOPSIS
        Creates a to-do block.

    .DESCRIPTION
        Creates the object of a to-do block. Add-NotionBlock or New-NotionPage sends it to Notion.
        Every parameter is optional, without parameters the block is empty.

    .PARAMETER RichText
        The text: one or more strings or rich text objects (see New-NotionRichText).
        Every object from the pipeline becomes a block of its own.

    .PARAMETER Checked
        The to-do is done and shown as checked.

    .PARAMETER Color
        The color of the text or its background.

    .PARAMETER Children
        The blocks inside this block.

    .EXAMPLE
        New-NotionToDoBlock -RichText "Buy milk" -Color blue

        Creates a blue to-do block.

    .EXAMPLE
        "one", "two" | New-NotionToDoBlock

        Creates two blocks.

    .OUTPUTS
        notion_to_do_block

    .LINK
        https://developers.notion.com/reference/block#to-do
    #>
    [CmdletBinding()]
    [OutputType([notion_to_do_block])]
    param (
        [Parameter(Position = 0, ValueFromPipeline)]
        [Alias('rich_text', 'Text', 'Content')]
        [object[]]$RichText,

        [Parameter()]
        [switch]$Checked,

        [Parameter(Position = 1)]
        [notion_color]$Color = [notion_color]::default,

        [Parameter()]
        [notion_block[]]$Children
    )

    process
    {
        $block = [notion_to_do_block]::new($RichText, $Checked, $Color)
        if ($Children)
        {
            $block.addChildren($Children)
        }
        $block.SetNotGivenParameters($PSBoundParameters)
        $block
    }
}
