function Format-NotionMarkdownText
{
    <#
    .SYNOPSIS
        Puts the marks of plain Markdown around a text.

    .DESCRIPTION
        Bold, italic and strikethrough have marks, everything else is left out and noted. Where Markdown would not read
        the marks, for example within a word next to a bracket, the tag stays: Markdown allows it.

    .PARAMETER Name
        The name of the tag: b, i, s, u or span.

    .PARAMETER Text
        The text between the tags, already plain Markdown.

    .PARAMETER Attribute
        The attributes of the tag.

    .PARAMETER Before
        What stands before the text.

    .PARAMETER After
        What comes after the text.

    .PARAMETER Lost
        Collects what plain Markdown cannot hold.

    .OUTPUTS
        [string]

    .EXAMPLE
        Format-NotionMarkdownText -Name b -Text 'Bold' -Before '' -After ' text' -Lost $lost
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string] $Name,

        [AllowEmptyString()]
        [string] $Text,

        [AllowEmptyString()]
        [string] $Attribute,

        [AllowEmptyString()]
        [string] $Before,

        [AllowEmptyString()]
        [string] $After,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [System.Collections.Generic.HashSet[string]] $Lost
    )

    $mark = @{ b = '**'; i = '*'; s = '~~' }[$Name]
    if (-not $mark)
    {
        if ($Name -eq 'u')
        {
            $null = $Lost.Add('underlines')
        }
        elseif ($Attribute -match 'color="(?!default")')
        {
            $null = $Lost.Add('colors')
        }
        return $Text
    }
    # Markdown wants the marks directly at the text
    $null = $Text -match '^(?<start>\s*)(?<text>.*?)(?<end>\s*)$|^(?<start>)(?<text>(?s:.*))(?<end>)$'
    $inner = $Matches['text']
    if (-not $inner)
    {
        return $Text
    }
    $left = "$Before$($Matches['start'])"
    $right = "$($Matches['end'])$After"
    $edge = '[\p{P}\p{S}]'
    $opens = $inner -notmatch "^$edge" -or $left -match "(^|\s|$edge)$"
    $closes = $inner -notmatch "$edge$" -or $right -match "^($|\s|$edge)"
    $joined = $left.EndsWith($mark[0]) -and -not $left.EndsWith("\$($mark[0])")
    if (-not $opens -or -not $closes -or $joined)
    {
        return "$($Matches['start'])<$Name>$inner</$Name>$($Matches['end'])"
    }
    return "$($Matches['start'])$mark$inner$mark$($Matches['end'])"
}
