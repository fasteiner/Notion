function Remove-NotionView
{
    <#
    .SYNOPSIS
        Deletes a view of a database.

    .DESCRIPTION
        Deletes a view for good: there is no trash for views, and no command brings one back. The entries of the
        database stay as they are. If a dashboard is deleted, its widgets are deleted with it.

        Notion refuses to delete the last view of a database. Remove-NotionDatabase removes the database instead.

    .PARAMETER ViewId
        The id of the view to delete. Ids and views can be piped in.

    .INPUTS
        [string], [notion_view]

    .OUTPUTS
        [notion_view]
        The deleted view, only with its id, type and parent. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Remove-NotionView -ViewId "a3f1b2c4-5678-4def-abcd-1234567890ab"

        Deletes the view after a confirmation.

    .EXAMPLE
        Get-NotionView -DatabaseId $databaseId | Where-Object name -eq "Test" | Remove-NotionView -WhatIf

        Shows which views would be deleted.

    .LINK
        https://developers.notion.com/reference/delete-view
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "High")]
    [OutputType([notion_view])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the view to delete")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$ViewId
    )

    process
    {
        if (-not $PSCmdlet.ShouldProcess("View $ViewId", "Delete for good"))
        {
            return
        }
        $response = Invoke-NotionApiCall -Uri "/views/$ViewId" -Method DELETE -APIVersion $script:NotionDataSourceVersion
        if ($null -ne $response)
        {
            [notion_view]::ConvertFromObject($response)
        }
    }
}
