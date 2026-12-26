function New-NotionRichText
{
    <#
    .SYNOPSIS
        Creates a rich text object: a text or an inline equation.

    .DESCRIPTION
        Creates formatted text for blocks, captions, comments and properties.
        A text with more than 2,000 characters becomes several objects, because the API accepts no longer ones.

    .PARAMETER Text
        The text itself, without any formatting.

    .PARAMETER Expression
        The KaTeX compatible string of an equation.

    .PARAMETER Annotations
        The formatting (see New-NotionRichTextAnnotation). Without it, the text looks like the text around it.

    .PARAMETER Link
        The URL the text links to.

    .EXAMPLE
        New-NotionRichText -Text "Hello World"

        Creates a text.

    .EXAMPLE
        $annotations = New-NotionRichTextAnnotation -Bold -Color blue
        New-NotionRichText -Text "Hello World" -Annotations $annotations -Link "https://example.com"

        Creates a bold blue link.

    .EXAMPLE
        New-NotionRichText -Expression "e = mc^2"

        Creates an equation inside a text.

    .OUTPUTS
        rich_text

    .LINK
        https://developers.notion.com/reference/rich-text
    #>
    [CmdletBinding(DefaultParameterSetName = 'Text')]
    [OutputType([rich_text])]
    param (
        [Parameter(Position = 0, ValueFromPipeline, ParameterSetName = 'Text')]
        [string]$Text,

        [Parameter(Mandatory, ParameterSetName = 'Equation')]
        [string]$Expression,

        [Parameter(Position = 1)]
        [object]$Annotations,

        [Parameter(Position = 2, ParameterSetName = 'Text')]
        [object]$Link
    )

    process
    {
        try
        {
            if ($PSCmdlet.ParameterSetName -eq 'Equation')
            {
                return New-NotionRichTextEquation -Expression $Expression -Annotations $Annotations
            }
            New-NotionRichTextText -Text $Text -Annotations $Annotations -Link $Link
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
}
