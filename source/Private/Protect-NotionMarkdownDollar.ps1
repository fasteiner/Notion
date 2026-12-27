function Protect-NotionMarkdownDollar
{
    <#
    .SYNOPSIS
        Escapes the dollar signs in plain Markdown that only look like the start of a formula.

    .DESCRIPTION
        A formula has no space after the first and before the last dollar sign, and no digit follows it, as in Pandoc. So
        "100 $ and 200 $" and "$5 and $6" are texts, and "$x^2$" is a formula.

    .PARAMETER Text
        The plain Markdown of a whole document.

    .OUTPUTS
        [string]

    .EXAMPLE
        Protect-NotionMarkdownDollar -Text 'From 100 $ to 200 $'
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string] $Text
    )

    do
    {
        # Without the first dollar sign, the second one may begin a real formula: look again after each round
        $document = Read-NotionPlainMarkdown -Text $Text
        $wrong = foreach ($formula in ('Markdig.Syntax.MarkdownObjectExtensions' -as [type])::Descendants($document))
        {
            if ($formula.GetType().Name -eq 'MathInline' -and $formula.DelimiterCount -eq 1 -and
                $Text.Substring($formula.Span.Start) -match '^(?s:\$\s|\$[^$]*\s\$|\$[^$]*\$\d)')
            {
                $formula.Span.Start
            }
        }
        foreach ($position in $wrong | Sort-Object -Descending)
        {
            $Text = $Text.Insert($position, '\')
        }
    } while ($wrong)
    return $Text
}
