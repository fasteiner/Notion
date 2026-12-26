function Get-NotionBlockChildren
{
    <#
    .SYNOPSIS
        Reads the blocks inside a Notion block or page.

    .DESCRIPTION
        The Get-NotionBlockChildren function returns the blocks directly inside a block or a page, all of them and in
        their order. It does not read what is inside these blocks, Get-NotionBlock does that.

    .PARAMETER Block
        The block whose children are read. Blocks can be piped in.

    .PARAMETER BlockId
        The ID of the block or page whose children are read. IDs and pages can be piped in.

    .EXAMPLE
        Get-NotionBlockChildren -BlockId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787"

        Reads the blocks inside the block or page with this ID.

    .EXAMPLE
        Get-NotionPage -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" | Get-NotionBlockChildren

        Reads the blocks of a page.

    .INPUTS
        [notion_block], [notion_page], [string]

    .OUTPUTS
        [notion_block]
        The blocks inside the block.

    .LINK
        https://developers.notion.com/reference/get-block-children
    #>
    [CmdletBinding(DefaultParameterSetName = "Id")]
    [OutputType([notion_block])]
    param (
        [Parameter(Mandatory = $true, ParameterSetName = "Block", ValueFromPipeline = $true, HelpMessage = "The block to get the children from")]
        [notion_block] $Block,

        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = "Id", ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the block to get the children from")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string] $BlockId
    )

    process
    {
        $id = $PSCmdlet.ParameterSetName -eq "Block" ? $Block.id : $BlockId
        foreach ($child in Invoke-NotionApiCall -Uri "/blocks/$id/children" -Method GET)
        {
            [notion_block]::ConvertFromObject($child)
        }
    }
}
