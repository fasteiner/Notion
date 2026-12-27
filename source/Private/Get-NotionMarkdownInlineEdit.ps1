function Get-NotionMarkdownInlineEdit
{
    <#
    .SYNOPSIS
        Finds the changes for one part of a text in plain Markdown.

    .DESCRIPTION
        A part is a piece of text, a line break, a link and so on, see Get-NotionMarkdownTextEdit.

    .PARAMETER Inline
        The part of the text, as Markdig read it.

    .PARAMETER Source
        The text of the whole document.

    .PARAMETER Quote
        How many quotes the text is in.

    .OUTPUTS
        [pscustomobject]

    .EXAMPLE
        Get-NotionMarkdownInlineEdit -Inline $inline -Source $text -Quote 0
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param (
        [Parameter(Mandatory = $true)]
        [object] $Inline,

        [Parameter(Mandatory = $true)]
        [string] $Source,

        [int] $Quote
    )

    $start = $Inline.Span.Start
    $length = $Inline.Span.Length
    switch ($Inline.GetType().Name)
    {
        'LineBreakInline'
        {
            # With the spaces around, and with the marks of the quotes in the next line
            $line = $Source.IndexOf("`n", $start)
            $from = $line
            while ($from -gt 0 -and $Source[$from - 1] -eq ' ') { $from-- }
            if ($Inline.IsBackslash) { $from = $start }
            $next = [regex]::new("\G[ \t]*(?:>[ \t]*){0,$Quote}").Match($Source, $line + 1)
            [pscustomobject]@{ Start = $from; Length = $next.Index + $next.Length - $from; Text = $Inline.IsHard ? '<br />' : ' ' }
        }
        'LiteralInline'
        {
            # Formulas are parts of their own, so each dollar sign here is only a character
            foreach ($match in [regex]::Matches($Source.Substring($start, $length), '(?<!\\)\$'))
            {
                if ($match.Index -or $start -eq 0 -or $Source[$start - 1] -ne '\')
                {
                    [pscustomobject]@{ Start = $start + $match.Index; Length = 0; Text = '\' }
                }
            }
        }
        'MathInline'
        {
            if ($Inline.DelimiterCount -eq 2)
            {
                [pscustomobject]@{ Start = $start; Length = $length; Text = "`$$("$($Inline.Content)".Trim())`$" }
            }
        }
        'HtmlInline'
        {
            if ($Inline.Tag.StartsWith('<!--'))
            {
                [pscustomobject]@{ Start = $start; Length = $length; Text = '' }
            }
        }
        'LinkInline'
        {
            $image = $Inline.IsImage ? $Inline : ($Inline.FirstChild ?? $null)
            if ($image -and $image.GetType().Name -eq 'LinkInline' -and $image.IsImage)
            {
                $label = -join ($image | ForEach-Object { "$_" })
                $label = $label ? $label : (($image.Url -replace '[?#].*$' -split '/')[-1])
                $label = $label -replace '([\\\[\]*_`$])', '\$1'
                if ($Inline.IsImage -and $Inline.Url -notmatch '^https?://')
                {
                    # Notion would make an empty image of it, without a hint
                    [pscustomobject]@{ Start = $start; Length = $length; Text = $label; LostImage = $Inline.Url }
                    return
                }
                $address = $Inline.Url -match '[()\s]' ? "<$($Inline.Url)>" : $Inline.Url
                [pscustomobject]@{ Start = $start; Length = $length; Text = "[$label]($address)" }
                return
            }
        }
    }
    if ($Inline -is [System.Collections.IEnumerable])
    {
        foreach ($child in $Inline)
        {
            Get-NotionMarkdownInlineEdit -Inline $child -Source $Source -Quote $Quote
        }
    }
}
