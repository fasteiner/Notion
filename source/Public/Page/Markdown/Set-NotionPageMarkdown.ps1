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
        The new content of the page. Use Clear for an empty page.

    .PARAMETER Path
        A Markdown file (UTF-8) with the new content, not empty. The path is taken literally.

    .PARAMETER Clear
        Deletes the whole content of the page, without new content.

    .PARAMETER AllowDeletingContent
        Allows the change to delete child pages or databases. Without it Notion rejects such a change.

    .EXAMPLE
        Set-NotionPageMarkdown -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -Path ./page.md -WhatIf

        Shows what would be replaced, without a change.

    .EXAMPLE
        Set-NotionPageMarkdown -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -Clear

        Empties a page.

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
        [ValidateNotNullOrEmpty()]
        [string] $Markdown,

        [Parameter(Mandatory = $true, ParameterSetName = "Path", HelpMessage = "The Markdown file with the new content")]
        [ValidateNotNullOrEmpty()]
        [string] $Path,

        [Parameter(Mandatory = $true, ParameterSetName = "Clear", HelpMessage = "Delete the whole content")]
        [ValidateScript({ [bool] $_ }, ErrorMessage = "-Clear deletes the whole content, -Clear:`$false does nothing. Use -Markdown or -Path to replace the content.")]
        [switch] $Clear,

        [Parameter(HelpMessage = "Allow the change to delete child pages or databases")]
        [switch] $AllowDeletingContent
    )

    process
    {
        try
        {
            $content = if ($Clear) { "" } elseif ($Path) { Read-NotionMarkdownFile -Path $Path } else { $Markdown }
        }
        catch
        {
            # Has to end the command, else it would go on without a text
            $PSCmdlet.ThrowTerminatingError($_)
        }
        if (-not $Clear -and [string]::IsNullOrWhiteSpace($content))
        {
            # Notion takes it for an empty text
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The new content has only spaces and line breaks, which would empty the page. The page was not changed. To empty it, use -Clear."),
                    'MarkdownEmpty', [System.Management.Automation.ErrorCategory]::InvalidArgument, $PageId))
        }
        $action = if ($Clear) { "Delete the whole content" } else { "Replace the whole content" }
        if ($PSCmdlet.ShouldProcess($PageId, $action))
        {
            Invoke-NotionPageMarkdownUpdate -PageId $PageId -Operation replace_content -Argument @{
                new_str                = $content -replace "`r`n", "`n" # Notion makes <br /> of `r`n
                allow_deleting_content = [bool] $AllowDeletingContent
            }
        }
    }
}
