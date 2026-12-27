function Format-NotionMarkdownItem
{
    <#
    .SYNOPSIS
        Writes a list item in plain Markdown.

    .DESCRIPTION
        The first line is the text of the item, everything after it is indented under the item.

    .PARAMETER Marker
        The mark of the item with its space: "- " or "1. ".

    .PARAMETER Task
        "[ ] " or "[x] " for a to-do.

    .PARAMETER Line
        The lines of Notion-flavored Markdown in the item.

    .PARAMETER Lost
        Collects what plain Markdown cannot hold.

    .OUTPUTS
        [string]

    .EXAMPLE
        Format-NotionMarkdownItem -Marker '- ' -Line 'Item', '', '- inside' -Lost $lost
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string] $Marker,

        [AllowNull()]
        [AllowEmptyString()]
        [string] $Task,

        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string[]] $Line,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [System.Collections.Generic.HashSet[string]] $Lost
    )

    $size = $Line[0].Trim() ? (Measure-NotionMarkdownBlock -Line $Line -Index 0) : 1
    $text = ConvertFrom-NotionMarkdownBlock -Line $Line[0..($size - 1)] -Lost $Lost
    $rest = $Line.Count -gt $size ? (ConvertFrom-NotionMarkdownBlock -Line $Line[$size..($Line.Count - 1)] -Lost $Lost) : ''
    if ($rest)
    {
        # A list may follow directly, anything else would continue the text
        $text += ($rest -match '^([-*+]|\d+[.)]) ' ? "`n" : "`n`n") + $rest
    }
    $indent = ' ' * $Marker.Length
    return "$Marker$Task" + ($text -replace '\n(?!\n)', "`n$indent")
}
