function Measure-NotionRequestSize
{
    <#
    .SYNOPSIS
        Returns the size of a part of a request in bytes.

    .DESCRIPTION
        The API accepts at most 500 KB in one request. This is the size of the JSON without indentation.

    .PARAMETER InputObject
        Any part of the body of the request.

    .EXAMPLE
        Measure-NotionRequestSize -InputObject $request
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory)]
        [object]$InputObject
    )

    $json = ConvertTo-Json -InputObject $InputObject -Depth 100 -EnumsAsStrings -Compress
    return [System.Text.Encoding]::UTF8.GetByteCount($json)
}
