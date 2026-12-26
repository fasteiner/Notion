function Set-NotionPageMarkdown
{
    <#
    .SYNOPSIS
        Replaces the whole content of a page with Markdown.

    .DESCRIPTION
        Deletes the content of a page and writes new content from Notion-flavored Markdown.
        The properties of the page do not change. Use Add-NotionPageMarkdown to insert content
        and Update-NotionPageMarkdown to change a part of it.

    .PARAMETER PageId
        The id of the page. Accepts ids and pages from the pipeline.

    .PARAMETER Markdown
        The new content of the page. An empty string clears the page.

    .PARAMETER Path
        A Markdown file (UTF-8) with the new content. The path is taken literally.

    .PARAMETER AllowDeletingContent
        Allows the change to delete child pages or databases. Without it Notion rejects such a change.

    .EXAMPLE
        Set-NotionPageMarkdown -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -Path ./page.md -WhatIf

        Shows what would be replaced, without a change.

    .EXAMPLE
        Get-NotionPageMarkdown -PageId $sourceId | Set-NotionPageMarkdown -PageId $targetId

        Copies the content of one page to another.

    .OUTPUTS
        notion_page_markdown

    .LINK
        https://developers.notion.com/reference/update-page-markdown
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "High", DefaultParameterSetName = "Markdown")]
    [OutputType([notion_page_markdown])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the page")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string] $PageId,

        [Parameter(Mandatory = $true, Position = 1, ParameterSetName = "Markdown", ValueFromPipelineByPropertyName = $true, HelpMessage = "The new content of the page")]
        [AllowEmptyString()]
        [string] $Markdown,

        [Parameter(Mandatory = $true, ParameterSetName = "Path", HelpMessage = "The Markdown file with the new content")]
        [ValidateNotNullOrEmpty()]
        [string] $Path,

        [Parameter(HelpMessage = "Allow the change to delete child pages or databases")]
        [switch] $AllowDeletingContent
    )

    process
    {
        $content = if ($Path) { Read-NotionMarkdownFile -Path $Path } else { $Markdown }
        if ($PSCmdlet.ShouldProcess($PageId, "Replace the whole content"))
        {
            Invoke-NotionPageMarkdownUpdate -PageId $PageId -Operation replace_content -Argument @{
                new_str                = $content
                allow_deleting_content = [bool] $AllowDeletingContent
            }
        }
    }
}
