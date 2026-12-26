function New-NotionBreadcrumbBlock
{
    <#
    .SYNOPSIS
        Creates a breadcrumb block.

    .DESCRIPTION
        Creates the object of a breadcrumb block, it shows where the page is in the workspace. It has no content.

    .EXAMPLE
        New-NotionBreadcrumbBlock

        Creates a breadcrumb block.

    .OUTPUTS
        notion_breadcrumb_block

    .LINK
        https://developers.notion.com/reference/block#breadcrumb
    #>
    [CmdletBinding()]
    [OutputType([notion_breadcrumb_block])]
    param ()

    [notion_breadcrumb_block]::new()
}
