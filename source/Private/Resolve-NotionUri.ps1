function Resolve-NotionUri
{
    <#
    .SYNOPSIS
        Returns the full address of an endpoint, or nothing if the key must not be sent there.

    .DESCRIPTION
        An endpoint such as "/users/me" is added to the address of Connect-Notion. A full address has to have the same
        scheme, host, port and path as the connected API. Every address has to be https, except on this computer.

    .PARAMETER Uri
        The endpoint or a full address.

    .PARAMETER AnyHost
        Accepts a full address outside of the connected API, for a call that brings its own key.

    .EXAMPLE
        Resolve-NotionUri -Uri "/users/me"

        Returns "https://api.notion.com/v1/users/me".

    .OUTPUTS
        [string]
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The endpoint or a full address")]
        [string]$Uri,
        [Parameter(HelpMessage = "Accept a full address outside of the connected API")]
        [switch]$AnyHost
    )

    $base = $script:NotionApiUri ? $script:NotionApiUri.TrimEnd("/") : "https://api.notion.com/v1"
    $isFull = $Uri -match "^[a-z][a-z0-9+.-]*://"
    if (-not $isFull)
    {
        $Uri = "$base/$($Uri.TrimStart("/"))"
    }
    $address = $Uri -as [uri]
    if (-not $address.IsAbsoluteUri -or ($address.Scheme -ne "https" -and -not ($address.Scheme -eq "http" -and $address.IsLoopback)))
    {
        return
    }
    if ($isFull -and -not $AnyHost)
    {
        $api = [uri]$base
        $sameServer = $address.Scheme -eq $api.Scheme -and $address.Host -eq $api.Host -and $address.Port -eq $api.Port
        $samePath = "$($address.AbsolutePath)/".StartsWith("$($api.AbsolutePath.TrimEnd("/"))/")
        if (-not ($sameServer -and $samePath))
        {
            return
        }
    }
    return $Uri
}
