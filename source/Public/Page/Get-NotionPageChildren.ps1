function Get-NotionPageChildren
{
    <#
    .SYNOPSIS
        Reads the content of a Notion page.

    .DESCRIPTION
        The Get-NotionPageChildren function returns the blocks of a page. It calls Get-NotionBlockChildren:
        for Notion, a page is a block as well.

    .PARAMETER PageId
        The ID of the page whose blocks are read. IDs and pages can be piped in.

    .INPUTS
        [string], [notion_page]

    .OUTPUTS
        [notion_block]
        The blocks of the page.

    .EXAMPLE
        Get-NotionPageChildren -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787"

        Reads the blocks of the page.

    .EXAMPLE
        Get-NotionPage -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" | Get-NotionPageChildren

        Reads the blocks of the piped page.

    .LINK
        https://developers.notion.com/reference/get-block-children
    #>
    [CmdletBinding()]
    [OutputType([notion_block])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the page to get the children from")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$PageId
    )

    process
    {
        Get-NotionBlockChildren -BlockId $PageId
    }
}
