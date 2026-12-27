function ConvertFrom-NotionMarkdownInline
{
    <#
    .SYNOPSIS
        Turns one text of Notion-flavored Markdown into plain Markdown.

    .DESCRIPTION
        Replaces the tags inside a text, such as <b> and <br />. Code, formulas, the targets of links and escaped
        characters stay as they are.

    .PARAMETER Text
        The text of one block, without the marks of the block.

    .PARAMETER LineBreak
        What a line break becomes: plain Markdown has none in headings and tables.

    .PARAMETER Lost
        Collects what plain Markdown cannot hold.

    .OUTPUTS
        [string]

    .EXAMPLE
        ConvertFrom-NotionMarkdownInline -Text '<b>Bold</b> text' -Lost $lost
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string] $Text,

        [string] $LineBreak = "\`n",

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [System.Collections.Generic.HashSet[string]] $Lost
    )

    $pattern = '(?<escape>\\.)|(?<code><code>(?s:(.*?))</code>)|(?<keep>(`+)(?!`).+?(?<!`)\2(?!`)|\]\((?:<[^>]*>|(?:[^()\s]|\([^()]*\))*)\)|(?<!\$)\$(?!\$)[^$\n]+\$)' +
        '|(?<break><br\s*/?>)|<(?<open>b|i|s|u|span)(?<attribute>\s[^>]*)?>|</(?<close>b|i|s|u|span)>' +
        '|(?<link><(?<name>date|mention|link-preview)(?<attribute>(?:\s[^>]*?)?)(?:/>|>(?<label>.*?)</\k<name>>))|\[\^(?<cite>https?://[^\]\s]+)\]'
    # Notion writes an address as a link to itself
    $Text = [regex]::Replace($Text, '(?<!!)\[(https?://(?:\\.|[^\]\\])+)\]\(<?([^)>\s]+)>?\)', {
            param ($match)
            ($match.Groups[1].Value -replace '\\(.)', '$1') -ceq $match.Groups[2].Value ? "<$($match.Groups[2].Value)>" : $match.Value
        })
    # A tag opens a new text on the stack, the end of the tag puts it into the one before
    $stack = [System.Collections.Generic.Stack[object]]::new()
    $stack.Push(@{ Name = ''; Text = '' })
    $position = 0
    foreach ($match in [regex]::Matches($Text, $pattern))
    {
        $stack.Peek().Text += $Text.Substring($position, $match.Index - $position)
        $position = $match.Index + $match.Length
        if ($match.Groups['open'].Success)
        {
            $stack.Push(@{ Name = $match.Groups['open'].Value; Text = ''; Attribute = $match.Groups['attribute'].Value })
        }
        elseif ($match.Groups['close'].Success -and $stack.Count -gt 1 -and $stack.Peek().Name -eq $match.Groups['close'].Value)
        {
            $part = $stack.Pop()
            $before = -join @($stack.ToArray().Text)[-1..(-$stack.Count)]
            $stack.Peek().Text += Format-NotionMarkdownText @part -Before $before -After $Text.Substring($position) -Lost $Lost
        }
        else
        {
            $stack.Peek().Text += ConvertFrom-NotionMarkdownToken -Match $match -LineBreak $LineBreak -After $Text.Substring($position)
        }
    }
    $result = $Text.Substring($position)
    while ($stack.Count -gt 1)
    {
        # The tag has no end, so it is a text
        $part = $stack.Pop()
        $result = "<$($part.Name)$($part.Attribute)>$($part.Text)$result"
    }
    $result = $stack.Pop().Text + $result
    # In a new line, a number with a point would begin a list
    $result = $result -replace '(?<=\\\n)(\d{1,9})([.)])(?=\s|$)', '$1\$2'
    # A line break at the end would be a backslash
    return $result -replace '(\\\n)+$'
}
