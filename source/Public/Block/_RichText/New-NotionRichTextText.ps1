function New-NotionRichTextText
{
    <#
    .SYNOPSIS
        Creates a rich text object of the type "text".

    .DESCRIPTION
        Creates formatted text for blocks, captions, comments and properties.
        A text with more than 2,000 characters becomes several objects, because the API accepts no longer ones.

    .PARAMETER Text
        The text itself, without any formatting.

    .PARAMETER Annotations
        The formatting (see New-NotionRichTextAnnotation). Without it, the text looks like the text around it.

    .PARAMETER Link
        The URL the text links to.

    .EXAMPLE
        New-NotionRichTextText -Text "Hello World"

        Creates a text.

    .EXAMPLE
        New-NotionRichTextText -Text "Hello World" -Annotations @{ bold = $true } -Link "https://example.com"

        Creates a bold link.

    .OUTPUTS
        rich_text

    .LINK
        https://developers.notion.com/reference/rich-text#text
    #>
    [CmdletBinding()]
    [OutputType([rich_text])]
    param (
        [Parameter(Position = 0, ValueFromPipeline)]
        [string]$Text,

        [Parameter(Position = 1)]
        [object]$Annotations,

        [Parameter(Position = 2)]
        [object]$Link
    )

    process
    {
        try
        {
            foreach ($part in [rich_text]::SplitText($Text))
            {
                [rich_text]::ConvertFromObject(@{
                        type        = 'text'
                        annotations = $Annotations
                        text        = @{
                            content = $part
                            link    = $Link
                        }
                    })
            }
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
