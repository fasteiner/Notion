function Expand-NotionBlock
{
    <#
    .SYNOPSIS
        Reads the children of a block, and their children, into the block.

    .DESCRIPTION
        Fills the property "children" of the block. Child pages inside the block are kept as they are,
        their content is not read. Every block with children costs one request.

    .PARAMETER Block
        The block that gets its children.

    .PARAMETER Depth
        The number of levels to read. 0 does nothing.

    .EXAMPLE
        Expand-NotionBlock -Block $block -Depth 2
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param (
        [Parameter(Mandatory = $true)]
        [notion_block] $Block,

        [Parameter(Mandatory = $true)]
        [int] $Depth
    )

    if (-not $Block.has_children -or $Depth -le 0)
    {
        return
    }
    # Unknown block types are returned as $null
    $Block.children = @(Get-NotionBlockChildren -Block $Block).Where({ $null -ne $_ })
    foreach ($child in $Block.children)
    {
        if ($child -isnot [notion_child_page_block])
        {
            Expand-NotionBlock -Block $child -Depth ($Depth - 1)
        }
    }
}
