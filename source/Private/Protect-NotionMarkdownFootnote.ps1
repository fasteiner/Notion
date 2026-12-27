function Protect-NotionMarkdownFootnote
{
    <#
    .SYNOPSIS
        Escapes the marks of footnotes in plain Markdown.

    .DESCRIPTION
        Notion has no footnotes and takes "[^1]" for a link to the address "1". An address is a source for Notion and stays.

    .PARAMETER Text
        The plain Markdown of a whole document.

    .OUTPUTS
        [string]

    .EXAMPLE
        Protect-NotionMarkdownFootnote -Text 'A claim[^1]'
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string] $Text
    )

    $marks = [regex]::Matches($Text, '(?<!\\)\[\^(?!https?://)[^\]\s]+\]')
    if (-not $marks.Count)
    {
        return $Text
    }
    # Not in code and formulas
    $document = Read-NotionPlainMarkdown -Text $Text
    $code = @(('Markdig.Syntax.MarkdownObjectExtensions' -as [type])::Descendants($document) |
            Where-Object { $_.GetType().Name -in 'CodeInline', 'CodeBlock', 'FencedCodeBlock', 'MathInline', 'MathBlock' }).Span
    foreach ($mark in $marks | Sort-Object -Property Index -Descending)
    {
        if (-not $code.Where({ $_.Start -le $mark.Index -and $_.End -ge $mark.Index }))
        {
            $Text = $Text.Insert($mark.Index, '\')
        }
    }
    return $Text
}
