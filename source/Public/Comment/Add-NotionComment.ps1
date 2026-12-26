function Add-NotionComment
{
    <#
    .SYNOPSIS
        Adds a comment to a Notion page or block, or a reply to a discussion.

    .DESCRIPTION
        Creates a comment through the Notion API and returns it.
        A comment goes to exactly one place: a page (-PageId, -Page), a block (-BlockId, -Block),
        a parent object (-Parent) or an existing discussion (-DiscussionId). A comment object made
        with New-NotionComment can be sent with -Comment.
        The integration needs the capability "Insert comments".

    .PARAMETER PageId
        The ID of the page to comment on.

    .PARAMETER Page
        The page to comment on, for example from Get-NotionPage. Accepts pipeline input.

    .PARAMETER BlockId
        The ID of the block to comment on.

    .PARAMETER Block
        The block to comment on, for example from Get-NotionBlock.

    .PARAMETER Parent
        The page or block to comment on as notion_parent object (page_id or block_id), for example from New-NotionParent.

    .PARAMETER DiscussionId
        The ID of the discussion to reply to (discussion_id of a comment from Get-NotionComment).

    .PARAMETER Comment
        A notion_comment object to send, for example from New-NotionComment. Only its parent or
        discussion_id and its rich_text are sent. Accepts pipeline input.

    .PARAMETER RichText
        The content of the comment: a string, rich text objects (New-NotionRichText) or an array of both.

    .PARAMETER DisplayName
        A custom name shown as the author of the comment instead of the integration's name.

    .PARAMETER DisplayNameType
        Whose name is shown as the author: integration (default of Notion), user (the user who
        authorised a public integration) or custom (needs -DisplayName).

    .PARAMETER FileUploadId
        The IDs of up to three uploaded files (file uploads with the status "uploaded") to attach.

    .EXAMPLE
        Add-NotionComment -PageId "12345678-90ab-cdef-1234-567890abcdef" -RichText "Please review."

        Adds a comment to a page.

    .EXAMPLE
        $comment = Get-NotionComment -PageId $pageId | Select-Object -First 1
        Add-NotionComment -DiscussionId $comment.discussion_id -RichText "Done."

        Replies to the discussion of the first comment of a page.

    .EXAMPLE
        Add-NotionComment -BlockId $blockId -RichText @((New-NotionRichText -Text "Important" -Annotations (New-NotionRichTextAnnotation -Bold)), " note") -DisplayName "Build bot"

        Adds a comment with bold text to a block, shown as written by "Build bot".

    .EXAMPLE
        New-NotionComment -Parent @{ page_id = $pageId } -RichText "Prepared" | Add-NotionComment

        Sends a comment object.

    .OUTPUTS
        [notion_comment]

    .LINK
        https://developers.notion.com/reference/create-a-comment
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "Low", DefaultParameterSetName = "PageId")]
    [OutputType([notion_comment])]
    param (
        [Parameter(Mandatory = $true, ParameterSetName = "PageId", ValueFromPipeline = $true, HelpMessage = "The ID of the page to comment on")]
        [ValidateNotNullOrEmpty()]
        [Alias("page_id")]
        [string]$PageId,

        [Parameter(Mandatory = $true, ParameterSetName = "Page", ValueFromPipeline = $true, HelpMessage = "The page to comment on")]
        [notion_page]$Page,

        [Parameter(Mandatory = $true, ParameterSetName = "BlockId", HelpMessage = "The ID of the block to comment on")]
        [ValidateNotNullOrEmpty()]
        [Alias("block_id")]
        [string]$BlockId,

        [Parameter(Mandatory = $true, ParameterSetName = "Block", ValueFromPipeline = $true, HelpMessage = "The block to comment on")]
        [notion_block]$Block,

        [Parameter(Mandatory = $true, ParameterSetName = "Parent", HelpMessage = "The page or block to comment on as parent object")]
        [notion_parent]$Parent,

        [Parameter(Mandatory = $true, ParameterSetName = "Discussion", HelpMessage = "The ID of the discussion to reply to")]
        [ValidateNotNullOrEmpty()]
        [Alias("discussion_id")]
        [string]$DiscussionId,

        [Parameter(Mandatory = $true, ParameterSetName = "Comment", ValueFromPipeline = $true, HelpMessage = "The notion_comment object to send. Can be generated using New-NotionComment.")]
        [notion_comment]$Comment,

        [Parameter(Mandatory = $true, ParameterSetName = "PageId", HelpMessage = "The content of the comment")]
        [Parameter(Mandatory = $true, ParameterSetName = "Page")]
        [Parameter(Mandatory = $true, ParameterSetName = "BlockId")]
        [Parameter(Mandatory = $true, ParameterSetName = "Block")]
        [Parameter(Mandatory = $true, ParameterSetName = "Parent")]
        [Parameter(Mandatory = $true, ParameterSetName = "Discussion")]
        [ValidateNotNullOrEmpty()]
        [Alias("rich_text")]
        [object[]]$RichText,

        [Parameter(HelpMessage = "A custom name shown as the author of the comment")]
        [ValidateNotNullOrEmpty()]
        [string]$DisplayName,

        [Parameter(HelpMessage = "Whose name is shown as the author: integration, user or custom")]
        [ValidateSet("integration", "user", "custom")]
        [string]$DisplayNameType,

        [Parameter(HelpMessage = "The IDs of up to three uploaded files to attach")]
        [ValidateCount(1, 3)]
        [ValidateNotNullOrEmpty()]
        [string[]]$FileUploadId
    )

    process
    {
        $target = switch ($PSCmdlet.ParameterSetName)
        {
            "PageId" { [notion_page_parent]::new($PageId) }
            "Page" { [notion_page_parent]::new($Page.id) }
            "BlockId" { [notion_block_parent]::new($BlockId) }
            "Block" { [notion_block_parent]::new($Block.id) }
            "Parent" { $Parent }
            "Comment" { $Comment.parent }
        }
        $discussion = $DiscussionId
        if ($PSCmdlet.ParameterSetName -eq "Comment")
        {
            $discussion = $Comment.discussion_id
            $content = $Comment.rich_text
        }
        else
        {
            try
            {
                $content = [notion_comment]::ConvertRichText($RichText)
            }
            catch
            {
                Write-Error "The rich text of the comment cannot be converted: $($_.Exception.Message)" -Category InvalidArgument -ErrorId "NotionCommentInvalidRichText" -TargetObject $RichText
                return
            }
        }

        # Exactly one of parent.page_id, parent.block_id or discussion_id
        $body = [ordered]@{}
        if ($discussion -and -not $target)
        {
            $body.discussion_id = $discussion
        }
        elseif ($target -and -not $discussion)
        {
            switch ($target.type)
            {
                "page_id" { $body.parent = [ordered]@{ page_id = $target.page_id } }
                "block_id" { $body.parent = [ordered]@{ block_id = $target.block_id } }
                default
                {
                    Write-Error "A comment belongs to a page or a block, not to a parent of type '$($target.type)'." -Category InvalidArgument -ErrorId "NotionCommentInvalidParent" -TargetObject $target
                    return
                }
            }
        }
        else
        {
            Write-Error "A comment needs either a parent (page or block) or a discussion_id, not both and not neither." -Category InvalidArgument -ErrorId "NotionCommentInvalidTarget" -TargetObject $Comment
            return
        }

        if (-not $content)
        {
            Write-Error "A comment needs rich text." -Category InvalidArgument -ErrorId "NotionCommentNoRichText"
            return
        }
        # Only the fields Notion accepts: no plain_text, no annotations set to null
        $body.rich_text = @($content.ForEach({ $_.ToRequest() }))

        if ($DisplayNameType -eq "custom" -and -not $DisplayName)
        {
            Write-Error "The display name type 'custom' needs -DisplayName." -Category InvalidArgument -ErrorId "NotionCommentNoDisplayName"
            return
        }
        if ($DisplayName -and $DisplayNameType -and $DisplayNameType -ne "custom")
        {
            Write-Error "-DisplayName sets a custom name; it cannot be combined with the display name type '$DisplayNameType'." -Category InvalidArgument -ErrorId "NotionCommentDisplayNameConflict"
            return
        }
        if ($DisplayName)
        {
            $body.display_name = [ordered]@{ type = "custom"; custom = [ordered]@{ name = $DisplayName } }
        }
        elseif ($DisplayNameType)
        {
            $body.display_name = [ordered]@{ type = $DisplayNameType }
        }
        if ($FileUploadId)
        {
            $body.attachments = @($FileUploadId.ForEach({ [ordered]@{ type = "file_upload"; file_upload_id = $_ } }))
        }

        $where = if ($body.discussion_id) { "discussion $($body.discussion_id)" } elseif ($body.parent.page_id) { "page $($body.parent.page_id)" } else { "block $($body.parent.block_id)" }
        if (-not $PSCmdlet.ShouldProcess($where, "Add Notion comment"))
        {
            return
        }
        $response = Invoke-NotionApiCall -Uri "/comments" -Method POST -Body $body
        if ($response)
        {
            return [notion_comment]::ConvertFromObject($response)
        }
    }
}
