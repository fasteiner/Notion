function Send-NotionBlockRequest
{
    <#
    .SYNOPSIS
        Sends blocks as children of a page or block, in parts the API accepts.

    .DESCRIPTION
        See Split-NotionBlockRequest for the limits of the API. Everything beyond them, for example more rows of
        a table, is added in further requests once its parent exists.
        Stops at the first request that fails. It never throws because of a failed request, so that the caller
        always learns what has been added.

    .PARAMETER ParentId
        The id of the page or block.

    .PARAMETER Children
        The blocks, as ConvertTo-NotionBlockRequest returns them.

    .PARAMETER Option
        Other fields of the request: position and notifications.

    .EXAMPLE
        Send-NotionBlockRequest -ParentId $pageId -Children $requests -Option @{ notifications = @{ mode = 'silent' } }

    .OUTPUTS
        PSCustomObject with
        Added:   the answers of the API in the order of the blocks
        Problem: what is missing, or $null
        Cause:   the terminating error of the failed request with -ErrorAction Stop, or $null
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory)]
        [string]$ParentId,

        [Parameter(Mandatory)]
        [object[]]$Children,

        [Parameter()]
        [hashtable]$Option = @{}
    )

    # Parts of at most 100 blocks, and 1,000 with all their children
    $parts = [System.Collections.Generic.List[object]]::new()
    $size = 0
    foreach ($child in $Children)
    {
        $later = @(Split-NotionBlockRequest -Block $child)
        $childSize = Measure-NotionBlockRequest -Block $child
        if ($parts.Count -eq 0 -or $parts[-1].Blocks.Count -ge 100 -or $size + $childSize -gt 1000)
        {
            $parts.Add(@{ Blocks = [System.Collections.Generic.List[object]]::new(); Later = [System.Collections.Generic.List[object]]::new() })
            $size = 0
        }
        foreach ($rest in $later)
        {
            $rest.Path[0] = $parts[-1].Blocks.Count
            $parts[-1].Later.Add($rest)
        }
        $parts[-1].Blocks.Add($child)
        $size += $childSize
    }
    # Every part is inserted at the same place. At the start or after a block the last part therefore has to go first.
    $lastFirst = $null -ne $Option.position
    if ($lastFirst)
    {
        $parts.Reverse()
    }
    $laterOption = $Option.Clone()
    $laterOption.Remove('position')

    $result = [PSCustomObject]@{
        Added   = [System.Collections.Generic.List[object]]::new()
        Problem = $null
        Cause   = $null
    }
    foreach ($part in $parts)
    {
        $body = $Option.Clone()
        $body.children = $part.Blocks.ToArray()
        $response = @()
        try
        {
            # With a position the API also returns the blocks behind the new ones
            $response = @(Invoke-NotionApiCall -Uri "/blocks/$ParentId/children" -Method PATCH -Body $body).Where({ $null -ne $_ }, 'First', $part.Blocks.Count)
        }
        catch
        {
            $result.Cause = $_
        }
        if ($response.Count -eq 0)
        {
            $which = $lastFirst ? 'last' : 'first'
            $result.Problem = $result.Added.Count -eq 0 ? 'No block was added.' :
            "Only the $which $($result.Added.Count) of $($Children.Count) blocks were added to $ParentId."
            return $result
        }
        $result.Added.InsertRange(($lastFirst ? 0 : $result.Added.Count), $response)

        foreach ($rest in $part.Later)
        {
            $inside = $null
            try
            {
                # The answer has only the first level, the blocks below have to be looked up
                $id = $response[$rest.Path[0]].id
                foreach ($index in ($rest.Path | Select-Object -Skip 1))
                {
                    $id = $id ? @(Invoke-NotionApiCall -Uri "/blocks/$id/children" -Method GET)[$index].id : $null
                }
                if ($id)
                {
                    $inside = Send-NotionBlockRequest -ParentId $id -Children $rest.Children -Option $laterOption
                    $result.Cause = $inside.Cause
                }
            }
            catch
            {
                $result.Cause = $_
            }
            if (-not $inside -or $inside.Problem)
            {
                $missing = $rest.Children.Count - ($inside ? $inside.Added.Count : 0)
                $result.Problem = "$($result.Added.Count) of $($Children.Count) blocks were added to $ParentId, but at least $missing block(s) inside the block $($response[$rest.Path[0]].id) are missing."
                return $result
            }
        }
    }
    return $result
}
