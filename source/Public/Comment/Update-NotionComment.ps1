function Update-NotionComment
{
    <#
    .SYNOPSIS
        Changes the text of a Notion comment.

    .DESCRIPTION
        Replaces the rich text of a comment and returns the updated comment.
        Notion lets an integration update only the comments it created; for any other comment the
        command writes an error that says so (Notion answers 404 for these).
        The integration needs the capability "Insert comments".

    .PARAMETER CommentId
        The ID of the comment to change.

    .PARAMETER Comment
        The comment to change, for example from Get-NotionComment. Accepts pipeline input.

    .PARAMETER RichText
        The new content of the comment: a string, rich text objects (New-NotionRichText) or an array of both.

    .EXAMPLE
        Update-NotionComment -CommentId "abcd1234-efgh-5678-ijkl-9012mnop3456" -RichText "Corrected text"

        Replaces the text of a comment.

    .EXAMPLE
        Get-NotionComment -PageId $pageId | Where-Object { $_.rich_text.plain_text -contains "TODO" } | Update-NotionComment -RichText "Done" -WhatIf

        Shows which comments of a page would be changed.

    .OUTPUTS
        [notion_comment]

    .LINK
        https://developers.notion.com/reference/update-a-comment
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "Medium", DefaultParameterSetName = "CommentId")]
    [OutputType([notion_comment])]
    param (
        [Parameter(Mandatory = $true, ParameterSetName = "CommentId", HelpMessage = "The ID of the comment to change")]
        [ValidateNotNullOrEmpty()]
        [Alias("Id")]
        [string]$CommentId,

        [Parameter(Mandatory = $true, ParameterSetName = "Comment", ValueFromPipeline = $true, HelpMessage = "The comment to change")]
        [notion_comment]$Comment,

        [Parameter(Mandatory = $true, HelpMessage = "The new content of the comment")]
        [ValidateNotNullOrEmpty()]
        [Alias("rich_text")]
        [object[]]$RichText
    )

    process
    {
        if ($PSCmdlet.ParameterSetName -eq "Comment")
        {
            $CommentId = $Comment.id
        }
        try
        {
            $content = [notion_comment]::ConvertRichText($RichText)
        }
        catch
        {
            Write-Error "The rich text of the comment cannot be converted: $($_.Exception.Message)" -Category InvalidArgument -ErrorId "NotionCommentInvalidRichText" -TargetObject $RichText
            return
        }
        if (-not $content)
        {
            Write-Error "A comment needs rich text." -Category InvalidArgument -ErrorId "NotionCommentNoRichText"
            return
        }
        if ($PSCmdlet.ShouldProcess($CommentId, "Update Notion comment"))
        {
            Invoke-NotionOwnCommentRequest -CommentId $CommentId -Method PATCH -Body @{ rich_text = @($content | Remove-NullValuesFromObject) } -Action "update"
        }
    }
}
