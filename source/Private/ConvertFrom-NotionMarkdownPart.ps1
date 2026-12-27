function ConvertFrom-NotionMarkdownPart
{
    <#
    .SYNOPSIS
        Turns one block of Notion-flavored Markdown into plain Markdown.

    .DESCRIPTION
        Takes the lines of exactly one block, see Measure-NotionMarkdownBlock.

    .PARAMETER Line
        The lines of the block, without the indentation around it.

    .PARAMETER Marker
        What stands before an item that Notion wrote as a tag: "- " or its number.

    .PARAMETER Lost
        Collects what plain Markdown cannot hold.

    .OUTPUTS
        [string]

    .EXAMPLE
        ConvertFrom-NotionMarkdownPart -Line '## Title' -Marker '- ' -Lost $lost
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string[]] $Line,

        [Parameter(Mandatory = $true)]
        [string] $Marker,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [System.Collections.Generic.HashSet[string]] $Lost
    )

    $first = $Line[0]
    switch -Regex ($first)
    {
        '^`{3,}'
        {
            # Notion's name for a code block without a language
            return (@($first -replace '^(`{3,})txt$', '$1') + ($Line | Select-Object -Skip 1)) -join "`n"
        }
        '^\$\$$'
        {
            return $Line -join "`n"
        }
        '^(?<marker>([-*+]|\d+[.)]) +)(?<task>\[[ x]\] )?(?<text>.*)$'
        {
            $width = $Matches['marker'].Length
            $content = @($Matches['text']) + ($Line | Select-Object -Skip 1 | ForEach-Object { $_.Length -gt $width ? $_.Substring($width) : '' })
            return Format-NotionMarkdownItem -Marker $Matches['marker'] -Task $Matches['task'] -Line $content -Lost $Lost
        }
        '^>'
        {
            return Format-NotionMarkdownQuote -Text (ConvertFrom-NotionMarkdownBlock -Line ($Line -replace '^> ?') -Lost $Lost)
        }
        '^\|'
        {
            return ($Line | ForEach-Object { ConvertFrom-NotionMarkdownInline -Text $_ -LineBreak '<br>' -Lost $Lost }) -join "`n"
        }
        '^#{1,6} '
        {
            return ConvertFrom-NotionMarkdownInline -Text $first -LineBreak ' ' -Lost $Lost
        }
        '^<(?!(b|i|s|u|span|code|br|date|mention|link-preview)\b)(?<name>[a-z][\w-]*)(?<attribute>\s[^>]*?)?(?<close>/)?>'
        {
            $tag = @{
                Name      = $Matches['name']
                Attribute = Get-NotionMarkdownAttribute -Text "$($Matches['attribute'])"
                Line      = @()
            }
            if ($Line.Count -gt 1)
            {
                $tag.Line = @($Line | Select-Object -Skip 1 | Select-Object -SkipLast 1)
            }
            elseif ($first -match "^<[^>]*>(?<text>.*)</$($tag.Name)>$")
            {
                $tag.Line = @($Matches['text'])
            }
            elseif ($first -notmatch '/>$')
            {
                break
            }
            return ConvertFrom-NotionMarkdownTag @tag -Marker $Marker -Lost $Lost
        }
    }
    return ConvertFrom-NotionMarkdownInline -Text (($Line -join "`n").Trim()) -Lost $Lost
}
