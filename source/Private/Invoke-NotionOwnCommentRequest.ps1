function Invoke-NotionOwnCommentRequest
{
    <#
    .SYNOPSIS
        Sends a request that changes a comment and explains a refusal for a comment of someone else.

    .DESCRIPTION
        Update-NotionComment and Remove-NotionComment use this function. Notion lets an integration update
        or delete only the comments it created; for any other comment it answers 404 (not found), the same as
        for a comment that does not exist. This function turns that answer into an error that says so.
        Other errors are passed on unchanged.

    .PARAMETER CommentId
        The ID of the comment to update or delete.

    .PARAMETER Method
        The HTTP method: PATCH to update, DELETE to delete.

    .PARAMETER Body
        The body of the request (for PATCH).

    .PARAMETER Action
        The word for the change in the error message, for example "update" or "delete".

    .EXAMPLE
        Invoke-NotionOwnCommentRequest -CommentId $id -Method DELETE -Action "delete"

        Deletes a comment of this integration.

    .OUTPUTS
        [notion_comment]
    #>
    [CmdletBinding()]
    [OutputType([notion_comment])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The ID of the comment")]
        [string]$CommentId,
        [Parameter(Mandatory = $true, HelpMessage = "The HTTP method")]
        [ValidateSet("PATCH", "DELETE")]
        [string]$Method,
        [Parameter(HelpMessage = "The body of the request")]
        [object]$Body,
        [Parameter(Mandatory = $true, HelpMessage = "The word for the change in the error message")]
        [string]$Action
    )

    $request = @{ Uri = "/comments/$CommentId"; Method = $Method }
    if ($PSBoundParameters.ContainsKey("Body"))
    {
        $request.Body = $Body
    }

    $apiErrors = @()
    $response = $null
    try
    {
        $response = Invoke-NotionApiCall @request -ErrorAction SilentlyContinue -ErrorVariable apiErrors
    }
    catch
    {
        # A terminating error replaces what -ErrorVariable collected on its way up.
        $apiErrors = @($_)
    }

    # The same error can arrive more than once (once per scope it passed): keep each exception once.
    $seen = [System.Collections.Generic.HashSet[object]]::new()
    $records = foreach ($apiError in $apiErrors)
    {
        $record = $apiError -is [System.Management.Automation.ErrorRecord] ? $apiError : $apiError.ErrorRecord
        if ($record -and $seen.Add($record.Exception))
        {
            $record
        }
    }

    $notFound = @($records).Where({
            ($_.CategoryInfo.Category -eq "ObjectNotFound") -or
            ($_.FullyQualifiedErrorId -like "Notion.object_not_found*") -or
            ("$($_.Exception.Message)" -match "\b404\b")
        })
    if ($notFound)
    {
        $message = "Comment $CommentId was not found, or it was not created by this integration: Notion lets an integration $Action only its own comments."
        Write-Error -Message $message -Category ObjectNotFound -ErrorId "NotionCommentNotFoundOrNotOwned" -TargetObject $CommentId
        return
    }
    foreach ($record in $records)
    {
        Write-Error -ErrorRecord $record
    }

    if ($response)
    {
        return [notion_comment]::ConvertFromObject($response)
    }
}
