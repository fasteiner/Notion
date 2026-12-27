function Get-NotionPageMarkdown
{
    <#
    .SYNOPSIS
        Reads the content of a page as Markdown.

    .DESCRIPTION
        Returns the content of a page as Notion-flavored Markdown, or writes it to a file.
        A warning tells if the Markdown is not the whole page. The ids of blocks that were not
        loaded are in the property unknown_block_ids and can be passed to this command as PageId.

    .PARAMETER PageId
        The id of the page, or of a block from unknown_block_ids. Accepts ids and pages from the pipeline.

    .PARAMETER OutFile
        Writes the Markdown to this file (UTF-8) instead of returning it. An existing file is overwritten.
        For several pages, use a script block that makes a name for each one.

    .PARAMETER PassThru
        Returns the result as well when it is written to a file.

    .PARAMETER IncludeTranscript
        Includes the transcripts of meeting notes. Without it Notion returns a placeholder with a link.

    .PARAMETER Plain
        Returns Markdown that other programs read, without the tags of Notion. A warning names what plain Markdown cannot
        hold. See ConvertFrom-NotionMarkdown.

    .EXAMPLE
        (Get-NotionPageMarkdown -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787").markdown

        Returns the content of the page as a string.

    .EXAMPLE
        Get-NotionPageMarkdown -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -OutFile ./page.md

        Writes the content of the page to a file.

    .EXAMPLE
        Get-NotionPageMarkdown -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -OutFile ./README.md -Plain

        Writes the page as plain Markdown, for example for GitHub.

    .EXAMPLE
        Get-NotionPage -PageId $pageId | Get-NotionPageMarkdown -OutFile { "./$($_.id).md" }

        Writes each page from the pipeline to a file of its own.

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

        [Parameter(ValueFromPipelineByPropertyName = $true, HelpMessage = "The file to write the Markdown to")]
        [ValidateNotNullOrEmpty()]
        [string] $OutFile,

        [Parameter(HelpMessage = "Return the result as well when it is written to a file")]
        [switch] $PassThru,

        [Parameter(HelpMessage = "Include the transcripts of meeting notes")]
        [switch] $IncludeTranscript,

        [Parameter(HelpMessage = "Return plain Markdown, without the tags of Notion")]
        [switch] $Plain
    )

    begin
    {
        $written = @{}
    }

    process
    {
        if ($OutFile)
        {
            $target = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($OutFile)
            if ($written.ContainsKey($target))
            {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                        [System.InvalidOperationException]::new("'$OutFile' already holds the page '$($written[$target])'. Use a file for each page, for example -OutFile { `"`$(`$_.id).md`" }."),
                        "OutFileUsedTwice",
                        [System.Management.Automation.ErrorCategory]::ResourceExists,
                        $PageId
                    ))
                return
            }
        }
        $uri = "/pages/$PageId/markdown?markdown_version=v2"
        if ($IncludeTranscript)
        {
            $uri += "&include_transcript=true"
        }
        $response = Invoke-NotionApiCall -uri $uri -method GET
        $result = ConvertTo-NotionPageMarkdown -Response $response
        if ($null -eq $result)
        {
            return
        }
        if ($Plain)
        {
            try
            {
                $result.markdown = ConvertFrom-NotionMarkdown -Markdown $result.markdown
            }
            catch
            {
                # Neither the file nor the result may hold a text that was not converted
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                        [System.InvalidOperationException]::new("The page '$PageId' could not be turned into plain Markdown: $($_.Exception.Message)", $_.Exception),
                        "MarkdownNotConverted", [System.Management.Automation.ErrorCategory]::InvalidResult, $PageId))
                return
            }
        }
        if ($OutFile)
        {
            Set-Content -LiteralPath $OutFile -Value "$($result.markdown)$($Plain ? "`n" : '')" -Encoding utf8NoBOM -NoNewline
            $written[$target] = $PageId
        }
        if (-not $OutFile -or $PassThru)
        {
            return $result
        }
    }
}
