function New-NotionColumnBlock
{
    <#
    .SYNOPSIS
        Creates a column block.

    .DESCRIPTION
        Creates the object of a column block. Add-NotionBlock or New-NotionPage sends it to Notion.

    .PARAMETER Children
        The blocks inside the column. The API needs at least one.
        All blocks from the pipeline belong to the same column.

    .PARAMETER WidthRatio
        The share of the width, between 0 and 1. Without it, all columns have the same width.

    .EXAMPLE
        New-NotionColumnBlock -Children (New-NotionParagraphBlock -RichText "left")

        Creates a column with a paragraph.

    .OUTPUTS
        notion_column_block

    .LINK
        https://developers.notion.com/reference/block#column-list-and-column
    #>
    [CmdletBinding()]
    [OutputType([notion_column_block])]
    param (
        [Parameter(Position = 0, ValueFromPipeline)]
        [notion_block[]]$Children,

        [Parameter()]
        [ValidateRange(0.0, 1.0)]
        [double]$WidthRatio
    )

    begin
    {
        $block = [notion_column_block]::new()
        if ($PSBoundParameters.ContainsKey('WidthRatio'))
        {
            $block.column.width_ratio = $WidthRatio
        }
    }

    process
    {
        foreach ($child in $Children)
        {
            $block.addChild($child)
        }
    }

    end
    {
        $block
    }
}
