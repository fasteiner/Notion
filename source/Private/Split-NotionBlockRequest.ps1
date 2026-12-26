function Split-NotionBlockRequest
{
    <#
    .SYNOPSIS
        Takes everything out of blocks that does not fit into one request.

    .DESCRIPTION
        The API accepts at most 100 blocks in one list and two levels of children in one request.
        Children beyond that are removed from the blocks and returned, with the place they belong to.
        They have to be added in further requests, once their parent exists.

    .PARAMETER Block
        The blocks of one request, as ToRequest() returns them. They are changed.

    .PARAMETER Path
        The place of the blocks: the index on every level above them.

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
        [int[]]$Path = @()
    )

    $limit = 100
    $maxLevel = 2
    for ($index = 0; $index -lt $Block.Count; $index++)
    {
        $content = $Block[$index].($Block[$index].type)
        $children = @($content.children)
        if (-not $content.children)
        {
            continue
        }
        $own = $Path + $index
        $keep = [Math]::Min($children.Count, $limit)
        if ($own.Count -gt $maxLevel)
        {
            $keep = 0
        }
        elseif ($own.Count -eq $maxLevel)
        {
            # These types cannot be created without children, so they are added as a whole. The first child has to stay,
            # because its parent may need one.
            $needsChildren = 1..$keep | Where-Object { $_ -lt $keep -and $children[$_].type -in @('table', 'column_list') } | Select-Object -First 1
            $keep = $needsChildren ?? $keep
        }
        if ($keep -eq 0 -and $Block[$index].type -in @('table', 'column_list'))
        {
            continue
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
        Split-NotionBlockRequest -Block $content.children -Path $own
    }
}
