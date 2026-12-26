function Join-NotionQueryString
{
    <#
    .SYNOPSIS
        Adds parameters to an address.

    .DESCRIPTION
        Names and values are escaped. Parameters that the address already has stay as they are.

    .PARAMETER Uri
        The address. It may have parameters already.

    .PARAMETER Parameter
        The parameters. An array repeats its parameter, a parameter without a value is left out.

    .EXAMPLE
        Join-NotionQueryString -Uri "https://api.notion.com/v1/users" -Parameter @{ page_size = 10 }

        Returns "https://api.notion.com/v1/users?page_size=10".

    .OUTPUTS
        [string]
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The address")]
        [string]$Uri,
        [Parameter(Mandatory = $true, HelpMessage = "The parameters")]
        [System.Collections.IDictionary]$Parameter
    )

    $pairs = foreach ($name in $Parameter.Keys)
    {
        foreach ($value in $Parameter[$name])
        {
            if ($null -ne $value)
            {
                $text = $value -is [bool] ? "$value".ToLowerInvariant() : [string]$value
                "$([uri]::EscapeDataString($name))=$([uri]::EscapeDataString($text))"
            }
        }
    }
    if (-not $pairs)
    {
        return $Uri
    }
    return $Uri + ($Uri.Contains("?") ? "&" : "?") + ($pairs -join "&")
}
