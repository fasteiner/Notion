function Get-NotionBlock
{
    <#
    .SYNOPSIS
        Retrieves a Notion block and its children up to a specified depth.

    .DESCRIPTION
        The Get-NotionBlock function retrieves a Notion block and its children up to a specified depth.
        It can accept either a block object or a block ID as input.

    .PARAMETER Block
        The block to get the children from. This parameter is mandatory if using the "Object" parameter set.
        Blocks can be piped in.

    .PARAMETER BlockId
        The block ID to get the children from. This parameter is mandatory if using the "ID" parameter set.
        IDs and pages can be piped in.

    .PARAMETER MaxDepth
        The maximum depth of children to retrieve. The default value is 5.
        0 returns the block without its children. Every block with children costs one request.

    .EXAMPLE
        Get-NotionBlock -BlockId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -MaxDepth 3

        Reads the block and three levels of the blocks inside it.

    .EXAMPLE
        Get-NotionPage -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" | Get-NotionBlock

        Reads a page as a block with its content. Get-NotionPageChildren -Recurse returns only the blocks of the page.

    .INPUTS
        [notion_block], [notion_page], [string]

    .OUTPUTS
        [notion_block]
        Returns a notion_block object representing the specified block, its children are in the property "children".
        The content of child pages inside the block is not retrieved.

    .NOTES
        This function requires the Invoke-NotionApiCall and Get-NotionBlockChildren functions to be defined.
    .LINK
        https://developers.notion.com/reference/get-block-children
    #>
    [OutputType([notion_block])]
    [CmdletBinding(DefaultParameterSetName = "ID")]
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, HelpMessage = "The block to get the children from", ParameterSetName = "Object")]
        [notion_block] $Block,
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The block Id to get the children from", ParameterSetName = "ID")]
        [alias("Id")]
        [string] $BlockId,
        [int] $MaxDepth = 5
    )

    process {
        if ($PSCmdlet.ParameterSetName -eq "Object")
        {
            $BlockId = $Block.id
        }
        $response = Invoke-NotionApiCall -Uri "/blocks/$BlockId" -Method GET
        if ($null -eq $response)
        {
            return
        }
        $result = [notion_block]::ConvertFromObject($response)
        if ($null -ne $result)
        {
            Expand-NotionBlock -Block $result -Depth $MaxDepth
        }
        return $result
    }
}
