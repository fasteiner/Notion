function New-NotionErrorRecord
{
    <#
    .SYNOPSIS
        Creates the error record for a request that Notion refused or that got no answer.

    .DESCRIPTION
        The message carries Notion's own code and explanation. The target object describes the request without
        its headers and its body.

    .PARAMETER Method
        The HTTP method of the request.

    .PARAMETER Uri
        The address of the request.

    .PARAMETER Response
        The answer as Invoke-NotionHttpRequest returned it.

    .EXAMPLE
        New-NotionErrorRecord -Method GET -Uri "https://api.notion.com/v1/users/me" -Response $response

        Creates an error record from the answer.

    .OUTPUTS
        [System.Management.Automation.ErrorRecord]
    #>
    [CmdletBinding()]
    [OutputType([System.Management.Automation.ErrorRecord])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions", "", Justification = "Creates an object only")]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The HTTP method of the request")]
        [string]$Method,
        [Parameter(Mandatory = $true, HelpMessage = "The address of the request")]
        [string]$Uri,
        [Parameter(Mandatory = $true, HelpMessage = "The answer of Invoke-NotionHttpRequest")]
        [object]$Response
    )

    $status = $Response.StatusCode
    $code = $Response.Content.code
    $explanation = $Response.Content.message
    $sourceIds = $null
    if ($Response.Exception)
    {
        $id = "NotionConnectionFailed"
        $category = [System.Management.Automation.ErrorCategory]::ConnectionError
        $message = "The request to Notion failed: $($Response.Exception.Message)"
    }
    elseif ($status -lt 400)
    {
        $id = "Notion.InvalidAnswer"
        $category = [System.Management.Automation.ErrorCategory]::InvalidResult
        $message = "The answer with HTTP status $status is not from Notion: it is no JSON object. Check the address and the proxy."
    }
    else
    {
        $id = $code ? "Notion.$code" : "Notion.HTTP$status"
        $category = switch ($status)
        {
            400 { "InvalidArgument" }
            401 { "AuthenticationError" }
            403 { "PermissionDenied" }
            404 { "ObjectNotFound" }
            409 { "ResourceBusy" }
            429 { "LimitsExceeded" }
            { $_ -ge 500 } { "ResourceUnavailable" }
            default { "InvalidOperation" }
        }
        $message = "Notion answered with HTTP error $status"
        $message += $code ? " ($code)" : ""
        $message += $explanation ? ": $explanation" : "."
        if ($Response.Content.additional_data.error_type -eq "multiple_data_sources_for_database")
        {
            $sourceIds = @($Response.Content.additional_data.child_data_source_ids)
            $databaseId = $Response.Content.additional_data.database_id
            $message += " The database has the data sources $($sourceIds -join ', '). Get-NotionDataSource -DatabaseId $databaseId returns them, Get-NotionDatabaseEntry, New-NotionPage and New-NotionRelationDatabaseProperty take one of them."
        }
    }

    $target = [pscustomobject]@{
        Method    = $Method
        Uri       = $Uri
        Status    = $status
        Code      = $code
        Message   = $explanation
        RequestId = $Response.Content.request_id
    }
    if ($sourceIds)
    {
        $target | Add-Member -MemberType NoteProperty -Name "DataSourceIds" -Value $sourceIds
    }
    return [System.Management.Automation.ErrorRecord]::new(
        [System.Net.Http.HttpRequestException]::new($message),
        $id,
        $category,
        $target
    )
}
