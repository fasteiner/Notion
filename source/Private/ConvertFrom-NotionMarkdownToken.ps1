function ConvertFrom-NotionMarkdownToken
{
    <#
    .SYNOPSIS
        Turns one mark inside a text of Notion-flavored Markdown into plain Markdown.

    .DESCRIPTION
        For the marks that have no text with marks of its own: line breaks, code, mentions, dates and escaped characters.
        ConvertFrom-NotionMarkdownInline finds them.

    .PARAMETER Match
        What ConvertFrom-NotionMarkdownInline found.

    .PARAMETER LineBreak
        What a line break becomes.

    .PARAMETER After
        The text after the mark.

    .OUTPUTS
        [string]

    .EXAMPLE
        ConvertFrom-NotionMarkdownToken -Match $match -LineBreak ' ' -After $rest
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [System.Text.RegularExpressions.Match] $Match,

        [Parameter(Mandatory = $true)]
        [string] $LineBreak,

        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string] $After
    )

    $group = $Match.Groups
    if ($group['break'].Success)
    {
        # In a new line, these would begin a list, a heading or a quote
        if ($LineBreak.Contains("`n") -and $After -match '^(?:(#{1,6}|[-+*]|=+|-+)(?:\s|$)|>)')
        {
            return "$LineBreak\"
        }
        return $LineBreak
    }
    if ($group['code'].Success)
    {
        $content = $group['code'].Value -replace '^<code>|</code>$' -replace '<\\+/code>', '</code>' -replace '\s*\n\s*', ' '
        $longest = ([regex]::Matches($content, '`+').Length | Measure-Object -Maximum).Maximum
        $mark = '`' * ($longest + 1)
        $space = $content -match '^`|`$' ? ' ' : ''
        return "$mark$space$content$space$mark"
    }
    if ($group['cite'].Success)
    {
        return "<$($group['cite'].Value)>"
    }
    if ($group['escape'].Success)
    {
        return $Match.Value -replace '^\\([{}^])$', '$1'
    }
    if (-not $group['link'].Success)
    {
        return $Match.Value
    }
    $attribute = Get-NotionMarkdownAttribute -Text $group['attribute'].Value
    if ($group['name'].Value -eq 'date')
    {
        $start = "$($attribute['start']) $($attribute['start-time'])".Trim()
        $end = "$($attribute['end']) $($attribute['end-time'])".Trim()
        return (@($start, $end | Where-Object { $_ }) -join ' - ') + ($attribute['time-zone'] ? " ($($attribute['time-zone']))" : '')
    }
    return Format-NotionMarkdownLink -Label $group['label'].Value -Address ($attribute['url'] ?? $attribute['source'])
}
