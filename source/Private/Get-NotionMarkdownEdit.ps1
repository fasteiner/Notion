function Get-NotionMarkdownEdit
{
    <#
    .SYNOPSIS
        Finds what has to change in plain Markdown before Notion reads it.

    .DESCRIPTION
        Goes through the blocks and returns the changes, each with Start, Length and Text. They do not overlap.

    .PARAMETER Container
        The document, or a block that holds others.

    .PARAMETER Source
        The text of the whole document.

    .PARAMETER Quote
        How many quotes the block is in.

    .OUTPUTS
        [pscustomobject]

    .EXAMPLE
        Get-NotionMarkdownEdit -Container $document -Source $text
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param (
        [Parameter(Mandatory = $true)]
        [object] $Container,

        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string] $Source,

        [int] $Quote = 0
    )

    foreach ($block in $Container)
    {
        $start = $block.Span.Start
        $length = $block.Span.Length
        switch ($block.GetType().Name)
        {
            'MathBlock' { }
            'FencedCodeBlock' { Get-NotionMarkdownFenceEdit -Block $block -Source $Source }
            'CodeBlock'
            {
                $line = $Source.LastIndexOf("`n", [Math]::Max($start - 1, 0)) + 1
                $indent = $Source.Substring($line) -replace '(?s)\S.*$'
                $indent = $indent.Substring(0, [Math]::Max($indent.Length - 4, 0))
                if (-not $Quote)
                {
                    $text = (@('```txt') + ($block.Lines.ToString().TrimEnd() -split "`n") + '```' | ForEach-Object { "$indent$_" }) -join "`n"
                    $code = $Source.Substring($line, $start + $length - $line).TrimEnd()
                    [pscustomobject]@{ Start = $line; Length = $code.Length; Text = $text }
                }
            }
            'HtmlBlock'
            {
                if ($Source.Substring($start, $length) -match '^\s*<!--(?s:.*)-->\s*$')
                {
                    [pscustomobject]@{ Start = $start; Length = $length; Text = '' }
                }
            }
            'HeadingBlock'
            {
                if ($Source[$start] -ne '#' -and $block.Inline.LastChild)
                {
                    [pscustomobject]@{ Start = $start; Length = 0; Text = '#' * $block.Level + ' ' }
                    $end = $block.Inline.LastChild.Span.End + 1
                    $line = [regex]::new('\G[ \t]*\n[ \t>]*(=+|-+)[ \t]*').Match($Source, $end)
                    [pscustomobject]@{ Start = $end; Length = $line.Length; Text = '' }
                }
                Get-NotionMarkdownTextEdit -Block $block -Source $Source -Quote $Quote
            }
            'ParagraphBlock' { Get-NotionMarkdownTextEdit -Block $block -Source $Source -Quote $Quote }
            default
            {
                if ($block -is [System.Collections.IEnumerable])
                {
                    Get-NotionMarkdownEdit -Container $block -Source $Source -Quote ($Quote + ($_ -eq 'QuoteBlock'))
                }
            }
        }
    }
}
