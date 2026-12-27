function Split-NotionMarkdownTable
{
    <#
    .SYNOPSIS
        Puts an empty line between a table and a text next to it.

    .DESCRIPTION
        Without it, the parser takes a table with a text directly before or after it for a paragraph. GitHub and Notion show a table.

    .PARAMETER Text
        The plain Markdown of a whole document.

    .OUTPUTS
        [string]

    .EXAMPLE
        Split-NotionMarkdownTable -Text $text
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string] $Text
    )

    $rows = [regex]::Matches($Text, '(?m)^[ \t>]*(?=[^\n]*\|)\|?[ \t]*:?-+:?[ \t]*(?:\|[ \t]*:?-+:?[ \t]*)*\|?[ \t]*$')
    if (-not $rows.Count)
    {
        return $Text
    }
    $code = @(Get-NotionMarkdownSpan -Text $Text)
    $lines = [System.Collections.Generic.List[string]]($Text -split "`n")
    $item = '^[ \t>]*(?:[-+*]|\d{1,9}[.)])[ \t]+'
    $isText = { param ($line) $line -match '[^\s>]' }
    $empty = { param ($line) ($line -replace '^([ \t>]*).*$', '$1').TrimEnd() -replace '^[ \t]+$' }
    $count = { param ($line) (($line -replace $item -replace '^[ \t>]+').Trim() -replace '^\||(?<!\\)\|$' -split '(?<!\\)\|').Count }
    $end = 0
    $places = foreach ($row in $rows)
    {
        $number = ($Text.Substring(0, $row.Index) -split "`n").Count - 1
        # A row of a table may look the same: "| - | - |"
        if ($number -eq 0 -or $number -lt $end -or
            $code.Where({ $_.Start -le $row.Index + $row.Length -and $_.End -ge $row.Index }) -or
            (& $count $lines[$number - 1]) -ne (& $count $lines[$number]))
        {
            continue
        }
        if ($number -gt 1 -and (& $isText $lines[$number - 2]) -and $lines[$number - 1] -notmatch $item)
        {
            $number - 1
        }
        $end = $number + 1
        while ($end -lt $lines.Count -and $lines[$end].Contains('|')) { $end++ }
        if ($end -lt $lines.Count -and (& $isText $lines[$end]) -and $lines[$end] -notmatch $item)
        {
            $end
        }
    }
    # From the end, so that the numbers of the lines before stay right
    foreach ($place in $places | Sort-Object -Descending -Unique)
    {
        $lines.Insert($place, (& $empty $lines[$place]))
    }
    return $lines -join "`n"
}
