function ConvertTo-NotionTextRequest
{
    <#
    .SYNOPSIS
        Converts a title or a description into the form the API expects in a request.

    .DESCRIPTION
        Texts and other plain values, such as a number or a date, become a text. Rich text objects are kept.
        Only $null and empty texts are left out: an empty result clears the field in Notion.
        Anything else throws, so that nothing gets lost.

    .PARAMETER Text
        The value that was given to -Title or -Description.

    .EXAMPLE
        $body.title = @(ConvertTo-NotionTextRequest -Text $Title)

    .OUTPUTS
        [hashtable]
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory = $true, Position = 0)]
        [AllowNull()]
        [AllowEmptyString()]
        [AllowEmptyCollection()]
        [object[]]$Text
    )

    [PagePropertiesBase]::GetTextRequest([rich_text]::ConvertFromObjects($Text))
}
