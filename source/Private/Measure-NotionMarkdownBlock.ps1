function Measure-NotionMarkdownBlock
{
    <#
    .SYNOPSIS
        Counts the lines of a block in Notion-flavored Markdown.

    .DESCRIPTION
        Returns how many lines belong to the block that begins at a line: a code block and a tag up to their end, a list
        item with what is indented under it.

    .PARAMETER Line
        The lines, without the indentation around them.

    .PARAMETER Index
        The line where the block begins.

    .OUTPUTS
        [int]

    .EXAMPLE
        Measure-NotionMarkdownBlock -Line $lines -Index 0
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string[]] $Line,

        [Parameter(Mandatory = $true)]
        [int] $Index
    )

    $first = $Line[$Index]
    $end = $Index + 1
    if ($first -match '^(`{3,})' -or $first -match '^(\$\$)$')
    {
        $close = "^$([regex]::Escape($Matches[1]))\s*$"
        while ($end -lt $Line.Count -and $Line[$end] -notmatch $close) { $end++ }
        return [Math]::Min($end + 1, $Line.Count) - $Index
    }
    if ($first -match '^([-*+]|\d+[.)]) +')
    {
        $indent = ' ' * $Matches[0].Length
        for ($next = $end; $next -lt $Line.Count -and (-not $Line[$next].Trim() -or $Line[$next].StartsWith($indent)); $next++)
        {
            if ($Line[$next].Trim()) { $end = $next + 1 }
        }
        return $end - $Index
    }
    if ($first -match '^(>|\|)')
    {
        $mark = $Matches[1]
        while ($end -lt $Line.Count -and $Line[$end].StartsWith($mark)) { $end++ }
        return $end - $Index
    }
    if ($first -match '^<([a-z][\w-]*)(\s[^>]*)?>$' -and $first -notmatch '/>$')
    {
        $name = $Matches[1]
        $depth = 1
        while ($end -lt $Line.Count -and $depth)
        {
            if ($Line[$end] -match '^\s*(`{3,})')
            {
                $close = "^\s*$($Matches[1])\s*$"
                do { $end++ } while ($end -lt $Line.Count -and $Line[$end] -notmatch $close)
            }
            elseif ($Line[$end] -match "^\s*<$name(\s[^>]*)?(?<!/)>$") { $depth++ }
            elseif ($Line[$end] -match "^\s*</$name>$") { $depth-- }
            $end++
        }
        # Without its end, the tag is only a line
        return $depth ? 1 : $end - $Index
    }
    # Only code within the text can hold a real line break
    $text = $first
    while ($end -lt $Line.Count -and [regex]::Matches($text, '<code>').Count -gt [regex]::Matches($text, '</code>').Count)
    {
        $text += $Line[$end]
        $end++
    }
    return $end - $Index
}
