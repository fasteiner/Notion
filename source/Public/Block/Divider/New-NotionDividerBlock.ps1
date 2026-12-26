function New-NotionDividerBlock
{
    <#
    .SYNOPSIS
        Creates a divider block.

    .DESCRIPTION
        Creates the object of a divider block, a horizontal line. It has no content.

    .EXAMPLE
        New-NotionDividerBlock

        Creates a divider block.

    .OUTPUTS
        notion_divider_block

    .LINK
        https://developers.notion.com/reference/block#divider
    #>
    [CmdletBinding()]
    [OutputType([notion_divider_block])]
    param ()

    [notion_divider_block]::new()
}
