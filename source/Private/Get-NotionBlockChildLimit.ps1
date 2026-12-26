function Get-NotionBlockChildLimit
{
    <#
    .SYNOPSIS
        Says how many children of a block can be part of the same request.

    .DESCRIPTION
        See Split-NotionBlockRequest for the limits of the API.

    .PARAMETER Type
        The type of the block, for example toggle.

    .PARAMETER Children
        The children of the block, as ToRequest() returns them.

    .PARAMETER Level
        The level of the children, 1 for the children of a block that is added directly.

    .PARAMETER MaxLevel
        The number of levels of children in the request.

    .EXAMPLE
        Get-NotionBlockChildLimit -Type toggle -Children $children -Level 1 -MaxLevel 2
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory)]
        [string]$Type,

        [Parameter(Mandatory)]
        [object[]]$Children,

        [Parameter(Mandatory)]
        [int]$Level,

        [Parameter(Mandatory)]
        [int]$MaxLevel
    )

    $limit = [Math]::Min($Children.Count, 100)
    if ($Type -in @('table', 'tab', 'column_list'))
    {
        # Only here if the block itself has to stay, so it needs its children. A table or tab block
        # inside a column of a request that is too large needs only one child.
        return $Type -ne 'column_list' -and $MaxLevel -eq 1 -and $Level -gt 1 ? 1 : $limit
    }
    if ($Level -gt $MaxLevel)
    {
        return $Type -eq 'column' ? 1 : 0
    }
    for ($index = 0; $index -lt $limit; $index++)
    {
        $isWhole = $Children[$index].type -eq 'column_list' -or ($Children[$index].type -in @('table', 'tab') -and $Level -ge $MaxLevel)
        $isNeeded = $Type -eq 'column' -and $index -eq 0
        if ($isWhole -and -not $isNeeded)
        {
            return $index
        }
    }
    return $limit
}
