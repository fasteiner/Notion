function Get-NotionMarkdownSpan
{
    <#
    .SYNOPSIS
        Finds where parts of some types are in plain Markdown.

    .DESCRIPTION
        For changes in the text that must not touch code, or only touch HTML.

    .PARAMETER Text
        The plain Markdown of a whole document.

    .PARAMETER Type
        The names of the types of Markdig. Without it: code and formulas.

    .OUTPUTS
        [object]

    .EXAMPLE
        Get-NotionMarkdownSpan -Text $text -Type 'CodeInline'
    #>
    [CmdletBinding()]
    [OutputType([object])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string] $Text,

        [string[]] $Type = @('CodeInline', 'CodeBlock', 'FencedCodeBlock', 'MathInline', 'MathBlock')
    )

    $document = Read-NotionPlainMarkdown -Text $Text
    foreach ($part in ('Markdig.Syntax.MarkdownObjectExtensions' -as [type])::Descendants($document))
    {
        if ($part.GetType().Name -in $Type)
        {
            $part.Span
        }
    }
}
