function Split-NotionBlockRequest
{
    <#
    .SYNOPSIS
        Takes everything out of blocks that does not fit into one request.

    .DESCRIPTION
        The API accepts at most 100 blocks in one list, two levels of children, and 1,000 blocks
        and 500 KB in one request.
        Children beyond that are removed from the blocks and returned, with the place they belong to.
        They have to be added in further requests, once their parent exists.

        Some blocks cannot be created without children: a table needs its rows, a tab block its tabs, a column list its columns and every
        column a block. If they do not fit, they are taken out as a whole, together with the blocks behind them.

    .PARAMETER Block
        The blocks of one request, as ToRequest() returns them. They are changed.

    .PARAMETER Path
        The place of the blocks: the index on every level above them.

    .PARAMETER MaxLevel
        The number of levels of children in the request.

    .PARAMETER MaxSize
        The size of the request in bytes. The default leaves room for the rest of the request.

    .EXAMPLE
        $later = Split-NotionBlockRequest -Block $requests

        $later[0].Path is for example 3, 0: the first child of the fourth block.

    .OUTPUTS
        PSCustomObject with Path and Children
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory)]
        [object[]]$Block,

        [Parameter()]
        [int[]]$Path = @(),

        [Parameter()]
        [int]$MaxLevel = 2,

        [Parameter()]
        [int]$MaxSize = 450000
    )

    for ($index = 0; $index -lt $Block.Count; $index++)
    {
        $type = $Block[$index].type
        $content = $Block[$index].$type
        if (-not $content.children)
        {
            continue
        }
        $children = @($content.children)
        $own = $Path + $index

        $level = $MaxLevel
        $isTooMuch = $Path.Count -eq 0 -and (
            (Measure-NotionBlockRequest -Block $Block[$index]) -gt 1000 -or (Measure-NotionRequestSize -InputObject $Block[$index]) -gt $MaxSize)
        if ($isTooMuch)
        {
            # Only the direct children go along
            $level = 1
        }
        $keep = Get-NotionBlockChildLimit -Type $type -Children $children -Level $own.Count -MaxLevel $level
        if ($isTooMuch -and $type -ne 'column_list')
        {
            $ownSize = Measure-NotionRequestSize -InputObject ($content | Select-Object -Property * -ExcludeProperty children)
            $keep = [Math]::Min($keep, (Get-NotionBlockSizeLimit -Type $type -Children $children -MaxSize ($MaxSize - $ownSize)))
        }
        if ($keep -lt $children.Count)
        {
            [PSCustomObject]@{
                Path     = $own
                Children = @($children[$keep..($children.Count - 1)])
            }
        }
        if ($keep -eq 0)
        {
            $content.PSObject.Properties.Remove('children')
            continue
        }
        $content.children = @($children[0..($keep - 1)])
        Split-NotionBlockRequest -Block $content.children -Path $own -MaxLevel $level
    }
}
