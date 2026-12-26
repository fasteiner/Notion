function New-NotionComment
{
    <#
    .SYNOPSIS
        Creates a local Notion comment object without sending it to the API.

    .DESCRIPTION
        Builds a notion_comment object on this computer. Send it with Add-NotionComment -Comment.
        A comment belongs either to a page or block (-Parent) or to an existing discussion (-DiscussionId).

    .PARAMETER Parent
        The page or block of the comment: a notion_parent (New-NotionParent), or a hashtable such as
        @{ page_id = "..." } or @{ block_id = "..." }.

    .PARAMETER DiscussionId
        The ID of the discussion the comment replies to.

    .PARAMETER RichText
        The content of the comment: a string, rich text objects (New-NotionRichText) or an array of both.

    .PARAMETER CreatedTime
        The creation time to store in the local object. Default: now. Notion sets its own when the comment is added.

    .PARAMETER LastEditedTime
        The last edited time to store in the local object. Default: the creation time.

    .PARAMETER CreatedBy
        The author to store in the local object. Notion sets its own when the comment is added.

    .EXAMPLE
        $comment = New-NotionComment -Parent @{ page_id = "12345678-abcd-efgh-ijkl-123456789012" } -RichText "This is a test comment."
        $comment | Add-NotionComment

        Creates a comment for a page and adds it.

    .EXAMPLE
        New-NotionComment -DiscussionId $discussionId -RichText (New-NotionRichText -Text "Done" -Annotations (New-NotionRichTextAnnotation -Bold))

        Creates a reply to a discussion with bold text.

    .OUTPUTS
        [notion_comment]
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates a local object only, nothing is sent')]
    [CmdletBinding()]
    [OutputType([notion_comment])]
    param (
        [Parameter(HelpMessage = "The page or block of the comment")]
        [object]$Parent,
        [Parameter(HelpMessage = "The ID of the discussion the comment replies to")]
        [Alias("discussion_id")]
        [string]$DiscussionId,
        [Parameter(HelpMessage = "The content of the comment")]
        [Alias("rich_text")]
        [object[]]$RichText,
        [Parameter(HelpMessage = "The creation time to store in the local object")]
        [Alias("created_time")]
        [string]$CreatedTime,
        [Parameter(HelpMessage = "The last edited time to store in the local object")]
        [Alias("last_edited_time")]
        [string]$LastEditedTime,
        [Parameter(HelpMessage = "The author to store in the local object")]
        [Alias("created_by")]
        [notion_user]$CreatedBy
    )

    return [notion_comment]::new($Parent, $DiscussionId, $CreatedTime, $LastEditedTime, $CreatedBy, $RichText)
}
