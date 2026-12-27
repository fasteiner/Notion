function ConvertFrom-NotionMarkdown
{
    <#
    .SYNOPSIS
        Turns the Markdown of Notion into plain Markdown.

    .DESCRIPTION
        Notion writes Markdown of its own, with tags such as <b> and <callout>. This command turns it into Markdown that
        other programs read. Get-NotionPageMarkdown -Plain does the same with a page.

        What plain Markdown does not have gets the nearest form: a callout is a quote, a toggle is a list item, columns
        follow each other, a bookmark, a file or a mention is a link. A warning names what was left out, such as colors.
        The address of a file that Notion hosts works for an hour.

    .PARAMETER Markdown
        The Markdown of Notion. Accepts texts and the result of Get-NotionPageMarkdown from the pipeline.

    .EXAMPLE
        ConvertFrom-NotionMarkdown -Markdown '<b>Bold</b> and <i>italic</i>'

        Returns "**Bold** and *italic*".

    .EXAMPLE
        Get-NotionPageMarkdown -PageId $pageId | ConvertFrom-NotionMarkdown | Set-Content ./page.md

        Writes a page to a file as plain Markdown.

    .INPUTS
        [string], [notion_page_markdown]

    .OUTPUTS
        [string]

    .LINK
        https://developers.notion.com/guides/data-apis/notion-flavored-markdown
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The Markdown of Notion")]
        [AllowEmptyString()]
        [string] $Markdown
    )

    process
    {
        $lost = [System.Collections.Generic.HashSet[string]]::new()
        ConvertFrom-NotionMarkdownBlock -Line ($Markdown -split '\r?\n') -Lost $lost
        if ($lost.Count)
        {
            Write-Warning "Plain Markdown cannot hold everything. Left out: $(($lost | Sort-Object) -join ', ')."
        }
    }
}
