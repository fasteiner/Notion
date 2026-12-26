function Get-NotionPageMarkdown
{
    <#
    .SYNOPSIS
        Reads the content of a page as Markdown.

    .DESCRIPTION
        Returns the content of a page as Notion-flavored Markdown, or writes it to a file.
        If Notion left out parts of the page, a warning says how many. Their ids are in the
        property unknown_block_ids and can be passed to this command as PageId.

    .PARAMETER PageId
        The id of the page, or of a block from unknown_block_ids. Accepts ids and pages from the pipeline.

    .PARAMETER OutFile
        Writes the Markdown to this file (UTF-8) instead of returning it. An existing file is overwritten.

    .PARAMETER PassThru
        Returns the result as well when it is written to a file.

    .PARAMETER IncludeTranscript
        Includes the transcripts of meeting notes. Without it Notion returns a placeholder with a link.

    .EXAMPLE
        (Get-NotionPageMarkdown -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787").markdown

        Returns the content of the page as a string.

    .EXAMPLE
        Get-NotionPageMarkdown -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -OutFile ./page.md

        Writes the content of the page to a file.

    .OUTPUTS
        notion_page_markdown

    .LINK
        https://developers.notion.com/reference/retrieve-page-markdown
    #>
    [CmdletBinding()]
    [OutputType([notion_page_markdown])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the page")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string] $PageId,

        [Parameter(HelpMessage = "The file to write the Markdown to")]
        [ValidateNotNullOrEmpty()]
        [string] $OutFile,

        [Parameter(HelpMessage = "Return the result as well when it is written to a file")]
        [switch] $PassThru,

        [Parameter(HelpMessage = "Include the transcripts of meeting notes")]
        [switch] $IncludeTranscript
    )

    process
    {
        $query = @{ markdown_version = "v2" }
        if ($IncludeTranscript)
        {
            $query.include_transcript = "true"
        }
        $response = Invoke-NotionApiCall -uri "/pages/$PageId/markdown" -method GET -QueryParameter $query
        if ($null -eq $response)
        {
            return
        }
        $result = [notion_page_markdown]::ConvertFromObject($response)
        if ($result.truncated)
        {
            Write-Warning "The Markdown of '$PageId' is not complete: $($result.unknown_block_ids.Count) block(s) were not loaded, see unknown_block_ids."
        }
        if ($OutFile)
        {
            Set-Content -LiteralPath $OutFile -Value $result.markdown -Encoding utf8NoBOM -NoNewline
        }
        if (-not $OutFile -or $PassThru)
        {
            return $result
        }
    }
}
