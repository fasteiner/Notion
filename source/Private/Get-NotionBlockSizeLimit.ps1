function Get-NotionBlockSizeLimit
{
    <#
    .SYNOPSIS
        Says how many children of a block fit into a request of a given size.

    .DESCRIPTION
        For a block that is too large as a whole. The children of its children are sent later and do not count.

    .PARAMETER Type
        The type of the block, for example toggle.

    .PARAMETER Children
        The children of the block, as ToRequest() returns them.

    .PARAMETER MaxSize
        The size of the request in bytes.

    .EXAMPLE
        Get-NotionBlockSizeLimit -Type toggle -Children $children -MaxSize 450000
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory)]
        [string]$Type,

        [Parameter(Mandatory)]
        [object[]]$Children,

        [Parameter(Mandatory)]
        [int]$MaxSize
    )

    # Without its first child the API does not accept these blocks
    $least = $Type -in @('table', 'tab', 'column') ? 1 : 0
    $size = 0
    for ($index = 0; $index -lt $Children.Count; $index++)
    {
        $child = $Children[$index]
        $size += Measure-NotionRequestSize -InputObject ($child.($child.type) | Select-Object -Property * -ExcludeProperty children)
        if ($size -gt $MaxSize)
        {
            return [Math]::Max($index, $least)
        }
    }
    return $Children.Count
}
