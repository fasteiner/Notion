function New-NotionTableOfContentsBlock
{
    <#
    .SYNOPSIS
        Creates a table of contents block.

    .DESCRIPTION
        Creates the object of a table of contents block. Notion fills it with the headings of the page.

    .PARAMETER Color
        The color of the text or its background.

    .EXAMPLE
        New-NotionTableOfContentsBlock -Color gray

        Creates a gray table of contents.

    .OUTPUTS
        notion_table_of_contents_block

    .LINK
        https://developers.notion.com/reference/block#table-of-contents
    #>
    [CmdletBinding()]
    [OutputType([notion_table_of_contents_block])]
    param (
        [Parameter(Position = 0)]
        [notion_color]$Color = [notion_color]::default
    )

    $block = [notion_table_of_contents_block]::new($Color)
    $block.SetNotGivenParameters($PSBoundParameters)
    $block
}
