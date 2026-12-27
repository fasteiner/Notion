function New-NotionRichTextEquation
{
    <#
    .SYNOPSIS
        Creates a Notion rich text object of type "equation".

    .DESCRIPTION
        Wraps the [rich_text_equation] class to create rich text equation objects with optional annotations and link information.

    .PARAMETER Expression
        The LaTeX expression for the equation.

    .PARAMETER Annotations
        Optional annotation object applied to the equation.

    .EXAMPLE
        New-NotionRichTextEquation -Expression "e = mc^2"

        Creates an equation inside a text.

    .OUTPUTS
        rich_text_equation
    #>
    [CmdletBinding()]
    [OutputType([rich_text_equation])]
    param (
        [Parameter(Mandatory = $true, Position = 0)]
        [string]
        $Expression,

        [Parameter(Position = 1)]
        [object]
        $Annotations
    )

    $payload = @{
        type        = 'equation'
        equation    = @{
            expression = $Expression
        }
        annotations = $Annotations
    }

    try
    {
        return [rich_text_equation][rich_text]::ConvertFromObject($payload)
    }
    catch
    {
        # Ends the script, also within if: $null would clear the field of a page. See docs/architecture.md, Errors.
        $ErrorActionPreference = 'Stop'
        throw $_
    }
}
