function Measure-NotionBlockRequest
{
    <#
    .SYNOPSIS
        Counts the blocks of a request, with all their children.

    .DESCRIPTION
        The API accepts at most 1,000 blocks in one request, children on every level included.

    .PARAMETER Block
        The blocks, as ToRequest() returns them.

    .EXAMPLE
        Measure-NotionBlockRequest -Block $requests
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]]$Block
    )

    $count = $Block.Count
    foreach ($item in $Block)
    {
        $children = $item.($item.type).children
        if ($children)
        {
            $count += Measure-NotionBlockRequest -Block $children
        }
    }
    return $count
}
