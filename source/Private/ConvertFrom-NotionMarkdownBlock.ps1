function ConvertFrom-NotionMarkdownBlock
{
    <#
    .SYNOPSIS
        Turns the blocks of Notion-flavored Markdown into plain Markdown.

    .DESCRIPTION
        Goes through the lines block by block. The content of lists, quotes and tags is converted by the same function.

    .PARAMETER Line
        The lines, without the indentation or the marks of the block they are in.

    .PARAMETER Lost
        Collects what plain Markdown cannot hold.

    .PARAMETER Numbered
        The <li> tags in these lines belong to a numbered list.

    .OUTPUTS
        [string]

    .EXAMPLE
        ConvertFrom-NotionMarkdownBlock -Line ($text -split "`n") -Lost $lost
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]] $Line,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [System.Collections.Generic.HashSet[string]] $Lost,

        [switch] $Numbered
    )

    $result = [System.Text.StringBuilder]::new()
    $last = ''
    $number = 0
    $index = 0
    while ($index -lt $Line.Count)
    {
        if (-not $Line[$index].Trim())
        {
            $index++
            continue
        }
        $size = Measure-NotionMarkdownBlock -Line $Line -Index $index
        $part = $Line[$index..($index + $size - 1)]
        $index += $size
        $marker = $Numbered ? "$($number + 1). " : '- '
        $text = ConvertFrom-NotionMarkdownPart -Line $part -Marker $marker -Lost $Lost
        if (-not $text)
        {
            continue
        }
        $number++
        # The items of one list stand together
        $kind = $text -match '^- ' ? 'bullet' : ($text -match '^\d+\. ' ? 'number' : '')
        if ($result.Length)
        {
            $null = $result.Append($kind -and $kind -eq $last ? "`n" : "`n`n")
        }
        $null = $result.Append($text)
        $last = $kind
    }
    return $result.ToString()
}
