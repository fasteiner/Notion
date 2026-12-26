function Invoke-NotionHttpRequest
{
    <#
    .SYNOPSIS
        Sends one HTTP request to the Notion API and returns the answer, whatever its status is.

    .DESCRIPTION
        The only place of the module that talks HTTP. It never throws and writes no error: a refused request
        comes back with its status code and Notion's answer, a request that got no answer with the exception.
        Invoke-NotionApiCall decides what happens then. Tests mock this function.

    .PARAMETER Uri
        The full address, with the query string.

    .PARAMETER Method
        The HTTP method, for example GET or PATCH.

    .PARAMETER Headers
        The request headers as a hashtable.

    .PARAMETER Body
        The request body as JSON. (Optional)

    .PARAMETER Form
        The fields of a multipart/form-data request, for example a file. (Optional)

    .PARAMETER TimeoutSeconds
        How long to wait for the answer. Notion itself gives up after 60 seconds. The default is 90 seconds, and 15 minutes
        for a form, because sending a file takes time.

    .EXAMPLE
        Invoke-NotionHttpRequest -Uri "https://api.notion.com/v1/users/me" -Method GET -Headers $headers

        Sends the request and returns the status code, the headers and the content of the answer.

    .OUTPUTS
        [pscustomobject] with StatusCode, RetryAfter (seconds, or $null), Content and Exception.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The full address of the request")]
        [string]$Uri,
        [Parameter(Mandatory = $true, HelpMessage = "The HTTP method")]
        [string]$Method,
        [Parameter(Mandatory = $true, HelpMessage = "The request headers")]
        [System.Collections.IDictionary]$Headers,
        [Parameter(HelpMessage = "The request body as JSON")]
        [string]$Body,
        [Parameter(HelpMessage = "The fields of a multipart/form-data request")]
        [System.Collections.IDictionary]$Form,
        [Parameter(HelpMessage = "The time limit in seconds")]
        [int]$TimeoutSeconds = $PSBoundParameters.ContainsKey("Form") ? 900 : 90
    )

    $request = @{
        Uri                = $Uri
        Method             = $Method
        Headers            = $Headers
        # A refused request is an answer like any other, not an error of PowerShell.
        SkipHttpErrorCheck = $true
        ErrorAction        = "Stop"
        TimeoutSec         = $TimeoutSeconds
        # The module writes its own, shorter line for each request.
        Verbose            = $false
        Debug              = $false
    }
    if ($PSBoundParameters.ContainsKey("Form"))
    {
        $request.Form = $Form
    }
    else
    {
        # Before PowerShell 7.4 a body without a charset is sent as ISO-8859-1.
        $request.ContentType = "application/json; charset=utf-8"
        if ($PSBoundParameters.ContainsKey("Body"))
        {
            $request.Body = $Body
        }
    }
    $answer = [pscustomobject]@{ StatusCode = 0; RetryAfter = $null; Content = $null; Exception = $null }
    $response = Invoke-NotionQuietly -ScriptBlock { param ($request) Invoke-WebRequest @request } -ArgumentList $request
    if ($response -is [System.Management.Automation.ErrorRecord])
    {
        # Only the reason: .NET quotes a header that it cannot send.
        $reason = $response.Exception.Message
        foreach ($value in $Headers.Values)
        {
            $reason = $reason.Replace([string]$value, "...").Replace(([string]$value -replace "^Bearer "), "...")
        }
        $answer.Exception = [System.Net.Http.HttpRequestException]::new($reason)
        return $answer
    }

    $answer.StatusCode = [int]$response.StatusCode
    $seconds = 0
    if ($response.Headers["Retry-After"] -and [int]::TryParse(@($response.Headers["Retry-After"])[0], [ref]$seconds))
    {
        $answer.RetryAfter = $seconds
    }
    # JSON is UTF-8. PowerShell before 7.4 reads it as ISO-8859-1 when the answer does not say so.
    $text = [System.Text.Encoding]::UTF8.GetString($response.RawContentStream.ToArray())
    if ($text)
    {
        $content = Invoke-NotionQuietly -ScriptBlock { param ($text) , (ConvertFrom-NotionJson -Json $text) } -ArgumentList $text
        $isUnreadable = $content -is [System.Management.Automation.ErrorRecord]
        $answer.Content = $isUnreadable ? $text : $content
        if ($isUnreadable)
        {
            Write-Verbose "The answer is not JSON."
        }
    }
    return $answer
}
