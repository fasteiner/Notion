function Get-NotionMarkdownTextEdit
{
    <#
    .SYNOPSIS
        Finds the changes inside a text of plain Markdown.

    .DESCRIPTION
        Line breaks, dollar signs, images, footnotes and comments, see ConvertTo-NotionMarkdown.

    .PARAMETER Block
        The paragraph, the heading or the cell of a table.

    .PARAMETER Source
        The text of the whole document.

    .PARAMETER Quote
        How many quotes the block is in.

    .OUTPUTS
        [pscustomobject]

    .EXAMPLE
        Get-NotionMarkdownTextEdit -Block $paragraph -Source $text -Quote 0
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param (
        [Parameter(Mandatory = $true)]
        [object] $Block,

        [Parameter(Mandatory = $true)]
        [string] $Source,

        [int] $Quote
    )

    $parts = @($Block.Inline | Where-Object { $null -ne $_ })
    $isImage = { param ($part) $part.GetType().Name -eq 'LinkInline' -and $part.IsImage }
    # Notion takes an image only as a block of its own, not as the text of an item, a cell or a heading
    $alone = $Block.GetType().Name -eq 'ParagraphBlock' -and $Block.Parent.GetType().Name -ne 'TableCell' -and
        -not ($Block.Parent.GetType().Name -eq 'ListItemBlock' -and $Block.Parent[0] -eq $Block) -and
        -not $parts.Where({ -not (& $isImage $_) -and $_.GetType().Name -ne 'LineBreakInline' -and "$_".Trim() })
    if ($alone -and $parts.Count)
    {
        foreach ($part in $parts.Where({ (& $isImage $_) -and $_.Url -notmatch '^https?://' }))
        {
            Get-NotionMarkdownInlineEdit -Inline $part -Source $Source -Quote $Quote
        }
        # Several images get an empty line in between
        for ($index = 1; $index -lt $parts.Count; $index++)
        {
            if (& $isImage $parts[$index])
            {
                $image = $parts.Where({ & $isImage $_ }).Where({ $_.Span.Start -lt $parts[$index].Span.Start }, 'Last')[0]
                $from = $image.Span.End + 1
                # The same marks and spaces as before the first image
                $prefix = $Source.Substring(0, $Block.Span.Start) -replace '(?s)^.*\n'
                [pscustomobject]@{ Start = $from; Length = $parts[$index].Span.Start - $from; Text = "`n$($prefix.TrimEnd())`n$prefix" }
            }
        }
        return
    }
    if ($parts.Count -eq 1 -and $parts[0].GetType().Name -eq 'MathInline' -and $parts[0].DelimiterCount -eq 2 -and -not $Quote)
    {
        # $$x$$ in one line: Notion wants the marks on lines of their own
        [pscustomobject]@{ Start = $parts[0].Span.Start; Length = $parts[0].Span.Length; Text = "`$`$`n$("$($parts[0].Content)".Trim())`n`$`$" }
        return
    }
    foreach ($part in $parts)
    {
        Get-NotionMarkdownInlineEdit -Inline $part -Source $Source -Quote $Quote
    }
}
