function Group-NotionBlockRequest
{
    <#
    .SYNOPSIS
        Divides blocks into the parts that fit into one request each.

    .DESCRIPTION
        See Split-NotionBlockRequest for the limits of the API. What does not fit into the request of its parent is
        taken out of the blocks and listed with the part.

    .PARAMETER Block
        The blocks, as ConvertTo-NotionBlockRequest returns them. They are changed.

    .EXAMPLE
        $parts = @(Group-NotionBlockRequest -Block $requests)
        $parts[0].Blocks are the blocks of the first request.

    .OUTPUTS
        System.Collections.Hashtable with
        Blocks: the blocks of one request
        Later:  what has to be added once they exist, see Split-NotionBlockRequest. The first index of Path is the place in Blocks.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory)]
        [object[]]$Block
    )

    # Parts of at most 100 blocks, 1,000 with all their children, and 500 KB with room for the rest of the request
    $maxSize = 450000
    $parts = [System.Collections.Generic.List[object]]::new()
    $count = 0
    $size = 0
    foreach ($child in $Block)
    {
        $later = @(Split-NotionBlockRequest -Block $child -MaxSize $maxSize)
        $childCount = Measure-NotionBlockRequest -Block $child
        $childSize = Measure-NotionRequestSize -InputObject $child
        if ($childSize -gt $maxSize)
        {
            Write-Warning -Message "A block of the type $($child.type) has $([Math]::Ceiling($childSize / 1000)) KB and cannot be divided. Notion accepts at most 500 KB in one request: shorten its text if it is refused."
        }
        if ($parts.Count -eq 0 -or $parts[-1].Blocks.Count -ge 100 -or $count + $childCount -gt 1000 -or $size + $childSize -gt $maxSize)
        {
            $parts.Add(@{ Blocks = [System.Collections.Generic.List[object]]::new(); Later = [System.Collections.Generic.List[object]]::new() })
            $count = 0
            $size = 0
        }
        foreach ($rest in $later)
        {
            $rest.Path[0] = $parts[-1].Blocks.Count
            $parts[-1].Later.Add($rest)
        }
        $parts[-1].Blocks.Add($child)
        $count += $childCount
        $size += $childSize
    }
    return $parts.ToArray()
}
