function Get-NotionBlockChildren
{
    <#
    .SYNOPSIS
        Reads the blocks inside a Notion block or page.

    .DESCRIPTION
        The Get-NotionBlockChildren function returns the blocks directly inside a block or a page, all of them and in
        their order. With -Recurse or -MaxDepth it also reads what is inside these blocks.

    .PARAMETER Block
        The block whose children are read. Blocks can be piped in.

    .PARAMETER BlockId
        The ID of the block or page whose children are read. IDs and pages can be piped in.

    .PARAMETER Recurse
        Reads the blocks inside the blocks as well, all levels. They are in the property "children" of their block.
        The content of child pages is not read. Every block with children costs one request.

    .PARAMETER MaxDepth
        The number of levels to read. 1 (default) reads only the blocks of the first level, 2 also the blocks inside
        them. It cannot be used together with -Recurse.

    .EXAMPLE
        Get-NotionBlockChildren -BlockId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787"

        Reads the blocks inside the block or page with this ID.

    .EXAMPLE
        Get-NotionPage -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" | Get-NotionBlockChildren

        Reads the blocks of a page.

    .EXAMPLE
        Get-NotionBlockChildren -BlockId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -MaxDepth 2

        Reads the blocks inside the block and the blocks inside these.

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
        [string] $BlockId,

        [Parameter(HelpMessage = "Read the blocks inside the blocks as well")]
        [switch] $Recurse,

        [Parameter(HelpMessage = "The number of levels to read")]
        [ValidateRange(1, [int]::MaxValue)]
        [int] $MaxDepth = 1
    )

    begin
    {
        if ($Recurse -and $PSBoundParameters.ContainsKey('MaxDepth'))
        {
            $exception = [System.ArgumentException]::new('Recurse and MaxDepth cannot be used together.')
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new($exception, 'RecurseAndMaxDepth', 'InvalidArgument', $MaxDepth))
        }
        $levels = $Recurse ? [int]::MaxValue : $MaxDepth
    }
    process
    {
        $id = $PSCmdlet.ParameterSetName -eq "Block" ? $Block.id : $BlockId
        foreach ($child in Invoke-NotionApiCall -Uri "/blocks/$id/children" -Method GET)
        {
            $result = [notion_block]::ConvertFromObject($child)
            if ($levels -gt 1 -and $result -isnot [notion_child_page_block])
            {
                Expand-NotionBlock -Block $result -Depth ($levels - 1)
            }
            $result
        }
    }
}
