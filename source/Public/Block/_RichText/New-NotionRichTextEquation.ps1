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
        # Ends the statement of the caller, too. Else a text that failed would be $null, which clears a property.
        # Not ThrowTerminatingError: within if, $( ) or a function that would end only the innermost statement, and the
        # value would be $null, which removes or clears something in Notion. Without the preference, -ErrorAction
        # SilentlyContinue would ignore the throw.
        $ErrorActionPreference = 'Stop'
        throw $_
    }
}
