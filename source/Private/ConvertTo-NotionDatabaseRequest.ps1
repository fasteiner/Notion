function ConvertTo-NotionDatabaseRequest
{
    <#
    .SYNOPSIS
        Converts title, description, icon and cover for the request of a database or a data source.

    .DESCRIPTION
        Takes the parameters that the caller of a command gave. What was not given is not in the request. A change can
        empty a field: an empty text, or null for the icon and the cover. For a new object there is nothing to empty.

    .PARAMETER Parameter
        The $PSBoundParameters of the calling command.

    .PARAMETER New
        The object is created: leaves out what is empty.

    .EXAMPLE
        $body = ConvertTo-NotionDatabaseRequest -Parameter $PSBoundParameters

        Returns the fields to change.

    .OUTPUTS
        [hashtable]
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The parameters that were given to the command")]
        [System.Collections.IDictionary]$Parameter,

        [Parameter(HelpMessage = "Leave out what is empty")]
        [switch]$New
    )

    $request = @{}
    foreach ($name in 'Title', 'Description')
    {
        if ($null -eq $Parameter[$name])
        {
            continue
        }
        $text = @(ConvertTo-NotionTextRequest -Text $Parameter[$name])
        if ($text -or -not $New)
        {
            $request[$name.ToLowerInvariant()] = $text
        }
    }
    foreach ($name in 'Icon', 'Cover')
    {
        if ($Parameter.ContainsKey($name) -and ($Parameter[$name] -or -not $New))
        {
            $request[$name.ToLowerInvariant()] = ConvertTo-NotionImageRequest -Value $Parameter[$name] -Cover:($name -eq 'Cover')
        }
    }
    return $request
}
