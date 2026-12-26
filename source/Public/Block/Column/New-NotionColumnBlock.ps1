function New-NotionColumnBlock
{
    <#
    .SYNOPSIS
        Creates a new Notion column block object.

    .DESCRIPTION
        This function creates a new instance of the notion_column_block class.
        Columns are placed in a column list, see New-NotionColumnListBlock.

    .PARAMETER Children
        The child blocks to include in the column.

    .PARAMETER WidthRatio
        The width of the column relative to the others in the list, a number between 0 and 1.
        The widths of all columns in a list should add up to 1. Without it, all columns have the same width.

    .EXAMPLE
        New-NotionColumnBlock -Children (New-NotionParagraphBlock -RichText "Text")

        Creates a column with one paragraph.

    .EXAMPLE
        $left = New-NotionColumnBlock -Children (New-NotionParagraphBlock -RichText "narrow") -WidthRatio 0.25
        $right = New-NotionColumnBlock -Children (New-NotionParagraphBlock -RichText "wide") -WidthRatio 0.75
        New-NotionColumnListBlock -Children $left, $right

        Creates a narrow and a wide column side by side.

    .OUTPUTS
        notion_column_block

    .LINK
        https://developers.notion.com/reference/block#column-list-and-column
    #>
    [CmdletBinding()]
    [OutputType([notion_column_block])]
    param (
        [Parameter(HelpMessage = "The blocks of the column")]
        [object[]]$Children = @(),

        [Parameter(HelpMessage = "The width of the column, a number between 0 and 1")]
        [double]$WidthRatio
    )

    process
    {
        if ($PSBoundParameters.ContainsKey('WidthRatio'))
        {
            return [notion_column_block]::new($Children, $WidthRatio)
        }
        return [notion_column_block]::new($Children)
    }
}
