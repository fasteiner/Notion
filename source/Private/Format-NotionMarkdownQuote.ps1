function Format-NotionMarkdownQuote
{
    <#
    .SYNOPSIS
        Writes a quote in plain Markdown.

    .DESCRIPTION
        Puts the mark of a quote before every line.

    .PARAMETER Text
        The content, already plain Markdown.

    .OUTPUTS
        [string]

    .EXAMPLE
        Format-NotionMarkdownQuote -Text 'A quote'
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string] $Text
    )

    if ($Text)
    {
        return ($Text -split "`n" | ForEach-Object { "> $_".TrimEnd() }) -join "`n"
    }
}
