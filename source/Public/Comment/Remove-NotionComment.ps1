function Remove-NotionComment
{
    <#
    .SYNOPSIS
        Deletes a Notion comment.

    .DESCRIPTION
        Deletes a comment and returns it. Asks for confirmation unless -Confirm:$false is given;
        -WhatIf shows what would be deleted.
        Notion lets an integration delete only the comments it created; for any other comment the
        command writes an error that says so (Notion answers 404 for these).
        The integration needs the capability "Insert comments".

    .PARAMETER CommentId
        The ID of the comment to delete.

    .PARAMETER Comment
        The comment to delete, for example from Get-NotionComment. Accepts pipeline input.

    .EXAMPLE
        Remove-NotionComment -CommentId "abcd1234-efgh-5678-ijkl-9012mnop3456"

        Deletes a comment after confirmation.

    .EXAMPLE
        Get-NotionComment -PageId $pageId | Remove-NotionComment -WhatIf

        Shows which comments of a page would be deleted.

    .OUTPUTS
        [notion_comment]

    .LINK
        https://developers.notion.com/reference/delete-a-comment
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "High", DefaultParameterSetName = "CommentId")]
    [OutputType([notion_comment])]
    param (
        [Parameter(Mandatory = $true, ParameterSetName = "CommentId", HelpMessage = "The ID of the comment to delete")]
        [ValidateNotNullOrEmpty()]
        [Alias("Id")]
        [string]$CommentId,

        [Parameter(Mandatory = $true, ParameterSetName = "Comment", ValueFromPipeline = $true, HelpMessage = "The comment to delete")]
        [notion_comment]$Comment
    )

    process
    {
        if ($PSCmdlet.ParameterSetName -eq "Comment")
        {
            $CommentId = $Comment.id
        }
        if ($PSCmdlet.ShouldProcess($CommentId, "Delete Notion comment"))
        {
            Invoke-NotionOwnCommentRequest -CommentId $CommentId -Method DELETE -Action "delete"
        }
    }
}
