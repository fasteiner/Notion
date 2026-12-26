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

    $texts = foreach ($item in $Text)
    {
        if ($null -eq $item -or $item -is [rich_text])
        {
            $item
            continue
        }
        if ($item -is [string] -or $item -is [System.ValueType])
        {
            if ("$item")
            {
                [rich_text_text]::new("$item")
            }
            continue
        }
        # The examples of Notion leave out the type of a text
        $value = $item.type -or -not $item.text ? $item : @{ type = 'text'; text = $item.text; annotations = $item.annotations }
        $richText = [rich_text]::ConvertFromObject($value)
        if (-not $richText)
        {
            throw "'$item' is neither a text nor a rich text object."
        }
        $richText
    }
    [PagePropertiesBase]::GetTextRequest(@($texts).Where({ $null -ne $_ }))
}
