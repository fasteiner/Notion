function Update-NotionPageMarkdown
{
    <#
    .SYNOPSIS
        Replaces text in the content of a page.

    .DESCRIPTION
        Searches the Notion-flavored Markdown of a page for a text and replaces it. The rest of
        the page does not change. Notion rejects the call if the text is not on the page, or if
        it is there more than once and ReplaceAll is not set.

    .PARAMETER PageId
        The id of the page. Accepts ids and pages from the pipeline.

    .PARAMETER OldText
        The text to replace, exactly as Get-NotionPageMarkdown returns it.

    .PARAMETER NewText
        The new text. An empty string removes the old text.

    .PARAMETER ReplaceAll
        Replaces every place where the text is found.

    .PARAMETER AllowDeletingContent
        Allows the change to delete child pages or databases. Without it Notion rejects such a change.

    .EXAMPLE
        Update-NotionPageMarkdown -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -OldText "Status: open" -NewText "Status: done"

        Replaces one text on the page.

    .OUTPUTS
        notion_page_markdown

    .LINK
        https://developers.notion.com/reference/update-page-markdown
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "High")]
    [OutputType([notion_page_markdown])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the page")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string] $PageId,

        [Parameter(Mandatory = $true, Position = 1, HelpMessage = "The text to replace")]
        [ValidateNotNullOrEmpty()]
        [string] $OldText,

        [Parameter(Mandatory = $true, Position = 2, HelpMessage = "The new text")]
        [AllowEmptyString()]
        [string] $NewText,

        [Parameter(HelpMessage = "Replace every place where the text is found")]
        [switch] $ReplaceAll,

        [Parameter(HelpMessage = "Allow the change to delete child pages or databases")]
        [switch] $AllowDeletingContent
    )

    process
    {
        if ($PSCmdlet.ShouldProcess($PageId, "Replace text"))
        {
            Invoke-NotionPageMarkdownUpdate -PageId $PageId -Operation update_content -Argument @{
                content_updates        = @(
                    @{
                        old_str             = $OldText -replace "`r`n", "`n"
                        new_str             = $NewText -replace "`r`n", "`n"
                        replace_all_matches = [bool] $ReplaceAll
                    }
                )
                allow_deleting_content = [bool] $AllowDeletingContent
            }
        }
    }
}
