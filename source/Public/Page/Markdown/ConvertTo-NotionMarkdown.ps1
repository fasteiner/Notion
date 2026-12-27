function ConvertTo-NotionMarkdown
{
    <#
    .SYNOPSIS
        Turns plain Markdown into the Markdown of Notion.

    .DESCRIPTION
        Notion reads some plain Markdown differently from other programs, or refuses it. This command changes these places
        and leaves everything else as it is. Set-NotionPageMarkdown -Plain and Add-NotionPageMarkdown -Plain do the same.

        - A code block without a language, or with one that Notion does not know, is plain text and not JavaScript.
        - A dollar sign is a dollar sign, only $x^2$ and $$ on lines of their own are formulas.
        - A line break in the file is a space, as Markdown defines it. Two spaces or a backslash at the end of the line make a
          line break in Notion.
        - An image inside a text becomes a link, because Notion refuses it. An image of its own stays an image.
        - Of an image that is not on the web, such as docs/logo.png, only the name is left, with a warning.
        - Headings that are underlined, code that is indented and the header of a file (front matter) are kept.
        - Notion has no footnotes: their marks stay as text.
        - Comments (<!-- -->) are left out.

        Notion has no alignment of table columns, and only one list where two follow each other.

    .PARAMETER Markdown
        The plain Markdown (CommonMark, with the tables and to-dos of GitHub). Accepts texts from the pipeline, each one is a
        document of its own: read a file with Get-Content -Raw.

    .EXAMPLE
        ConvertTo-NotionMarkdown -Markdown 'From 100 $ to 200 $'

        Returns "From 100 \$ to 200 \$", which Notion shows as "From 100 $ to 200 $".

    .INPUTS
        [string]

    .OUTPUTS
        [string]

    .LINK
        https://developers.notion.com/guides/data-apis/notion-flavored-markdown
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, HelpMessage = "The plain Markdown")]
        [AllowEmptyString()]
        [string] $Markdown
    )

    process
    {
        $text = $Markdown -replace '\r\n?', "`n"
        if ($text -match '\A---\n(?<content>[\w-]+:(?s:.*?)\n)(?:---|\.\.\.)[ \t]*(?:\n|\z)')
        {
            $text = "``````yaml`n$($Matches['content'])```````n`n" + $text.Substring($Matches[0].Length)
        }
        $text = Split-NotionMarkdownTable -Text (Remove-NotionMarkdownComment -Text $text)
        $text = Protect-NotionMarkdownDollar -Text (Protect-NotionMarkdownFootnote -Text $text)
        $document = Read-NotionPlainMarkdown -Text $text
        if (-not @($document).Where({ $_.GetType().Name -ne 'LinkReferenceDefinitionGroup' }))
        {
            # Only definitions of links, also used as comments: "[//]: # (comment)". Nothing of them is shown
            return ''
        }
        $edits = Get-NotionMarkdownEdit -Container $document -Source $text
        $images = @($edits.LostImage | Where-Object { $_ } | ForEach-Object { $_.Length -gt 60 ? "$($_.Substring(0, 60))..." : $_ })
        if ($images)
        {
            Write-Warning "Notion takes images only from the web. Only the name is left of: $($images -join ', '). Send-NotionFile and New-NotionImageBlock add such an image to a page."
        }
        # From the end, so that the positions before stay right
        foreach ($edit in $edits | Sort-Object -Property Start -Descending)
        {
            $text = $text.Remove($edit.Start, $edit.Length).Insert($edit.Start, $edit.Text)
        }
        return $text
    }
}
