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

    .PARAMETER Rest
        Instead of Children: the parts from Group-NotionBlockRequest when the first one was already sent with a new
        page. Only what is missing is added.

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
    [CmdletBinding(DefaultParameterSetName = 'Children')]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory)]
        [string]$ParentId,

        [Parameter(Mandatory, ParameterSetName = 'Children')]
        [object[]]$Children,

        [Parameter(Mandatory, ParameterSetName = 'Rest')]
        [object[]]$Rest,

        [Parameter()]
        [hashtable]$Option = @{}
    )

    $isSent = $PSCmdlet.ParameterSetName -eq 'Rest'
    $parts = [System.Collections.Generic.List[object]]::new([object[]]($isSent ? $Rest : @(Group-NotionBlockRequest -Block $Children)))
    $total = ($parts | ForEach-Object { $_.Blocks.Count } | Measure-Object -Sum).Sum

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
    foreach ($current in $parts)
    {
        $body = $Option.Clone()
        $body.children = $current.Blocks.ToArray()
        $response = @()
        try
        {
            if ($isSent)
            {
                # Only what goes inside these blocks needs their ids
                $response = $current.Later.Count -eq 0 ? $current.Blocks.ToArray() :
                @(Invoke-NotionApiCall -Uri "/blocks/$ParentId/children" -Method GET -First $current.Blocks.Count)
            }
            else
            {
                # With a position the API also returns the blocks behind the new ones
                $response = @(Invoke-NotionApiCall -Uri "/blocks/$ParentId/children" -Method PATCH -Body $body).Where({ $null -ne $_ }, 'First', $current.Blocks.Count)
            }
        }
        catch
        {
            $result.Cause = $_
        }
        if ($isSent -and $response.Count -eq 0)
        {
            $result.Problem = "The first $($current.Blocks.Count) of $total blocks were added to $ParentId, but they could not be read afterwards. What belongs inside them is incomplete."
            return $result
        }
        $isSent = $false
        if ($response.Count -eq 0)
        {
            $which = $lastFirst ? 'last' : 'first'
            $result.Problem = $result.Added.Count -eq 0 ? 'No block was added.' :
            "Only the $which $($result.Added.Count) of $total blocks were added to $ParentId."
            return $result
        }
        $result.Added.InsertRange(($lastFirst ? 0 : $result.Added.Count), $response)

        foreach ($missingPart in $current.Later)
        {
            $inside = $null
            try
            {
                # The answer has only the first level, the blocks below have to be looked up
                $id = $response[$missingPart.Path[0]].id
                foreach ($index in ($missingPart.Path | Select-Object -Skip 1))
                {
                    $id = $id ? @(Invoke-NotionApiCall -Uri "/blocks/$id/children" -Method GET)[$index].id : $null
                }
                if ($id)
                {
                    $inside = Send-NotionBlockRequest -ParentId $id -Children $missingPart.Children -Option $laterOption
                    $result.Cause = $inside.Cause
                }
            }
            catch
            {
                $result.Cause = $_
            }
            if (-not $inside -or $inside.Problem)
            {
                $missing = $missingPart.Children.Count - ($inside ? $inside.Added.Count : 0)
                $result.Problem = "$($result.Added.Count) of $total blocks were added to $ParentId, but at least $missing block(s) inside the block $($response[$missingPart.Path[0]].id) are missing."
                return $result
            }
        }
    }
    return $result
}
