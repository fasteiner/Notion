function Get-NotionMarkdownAttribute
{
    <#
    .SYNOPSIS
        Reads the attributes of a tag.

    .DESCRIPTION
        Returns the attributes of a tag in Notion-flavored Markdown as a hashtable.

    .PARAMETER Text
        The text between the name of the tag and its end.

    .OUTPUTS
        [hashtable]

    .EXAMPLE
        (Get-NotionMarkdownAttribute -Text ' ratio="50" color="red"').color
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string] $Text
    )

    $attribute = @{}
    foreach ($match in [regex]::Matches($Text, '([\w-]+)="([^"]*)"'))
    {
        $attribute[$match.Groups[1].Value] = [System.Net.WebUtility]::HtmlDecode($match.Groups[2].Value)
    }
    return $attribute
}
