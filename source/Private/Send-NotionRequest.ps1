function Send-NotionRequest
{
    <#
    .SYNOPSIS
        Sends a request to Notion and sends it again when that can help.

    .DESCRIPTION
        HTTP 429 and 529 mean that Notion did not process the request. After HTTP 500, 502, 503 and 504 that is unclear,
        so only GET requests are sent again. The function waits as long as Notion asks, longer if it happens again, and
        gives up after five retries. Every other answer is returned as it is.

    .PARAMETER Uri
        The full address, with the query string.

    .PARAMETER Method
        The HTTP method, for example GET or PATCH.

    .PARAMETER Headers
        The request headers as a hashtable.

    .PARAMETER Body
        The request body as JSON. (Optional)

    .PARAMETER Form
        The fields of a multipart/form-data request. (Optional)

    .PARAMETER FileName
        A log file that gets one line for each request. (Optional)

    .EXAMPLE
        Send-NotionRequest -Uri "https://api.notion.com/v1/users/me" -Method GET -Headers $headers

        Returns the answer of Notion.

    .OUTPUTS
        [pscustomobject] as Invoke-NotionHttpRequest returns it.

    .LINK
        https://developers.notion.com/reference/request-limits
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
        [Parameter(HelpMessage = "A log file")]
        [string]$FileName
    )

    $maxRetries = 5
    $request = @{} + $PSBoundParameters
    $request.Remove("FileName")
    for ($retry = 1; ; $retry++)
    {
        $response = Invoke-NotionHttpRequest @request
        $result = $response.Exception ? $response.Exception.Message : "HTTP $($response.StatusCode)"
        "$Method $($Uri): $result" | Add-NotionLogToFile -FileName $FileName -Level INFO

        $isSlowedDown = $response.StatusCode -in 429, 529
        $isServerError = $Method -eq "GET" -and $response.StatusCode -in 500, 502, 503, 504
        # A blocked integration stays blocked.
        $isBlocked = $response.Content.additional_data.rate_limit_reason -eq "public_api_request_blocked"
        if (-not ($isSlowedDown -or $isServerError) -or $isBlocked -or $retry -gt $maxRetries)
        {
            return $response
        }
        $defaultWait = $isSlowedDown ? 60 : 1
        $wait = [Math]::Max($response.RetryAfter ?? $defaultWait, [Math]::Pow(2, $retry - 1))
        Write-Warning "Notion cannot answer now ($result). Waiting $wait seconds, retry $retry of $maxRetries."
        Start-Sleep -Seconds $wait
    }
}
