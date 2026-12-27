function Format-NotionMarkdownLink
{
    <#
    .SYNOPSIS
        Writes a link in plain Markdown.

    .DESCRIPTION
        Without a label the name of the file or the address is the text of the link. What has no address for a browser,
        such as a mentioned person, is only the label.

    .PARAMETER Label
        The text of the link, as Markdown.

    .PARAMETER Address
        Where the link leads to.

    .OUTPUTS
        [string]

    .EXAMPLE
        Format-NotionMarkdownLink -Label 'Notion' -Address 'https://www.notion.com'
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [AllowEmptyString()]
        [string] $Label,

        [AllowEmptyString()]
        [AllowNull()]
        [string] $Address
    )

    if ($Address -notmatch '^https?://')
    {
        return $Label
    }
    if (-not $Label)
    {
        # A file that Notion hosts has a very long address
        if ($Address -notmatch '[?&]X-Amz-')
        {
            return "<$Address>"
        }
        $Label = [uri]::UnescapeDataString(($Address -replace '\?.*$' -split '/')[-1]) -replace '([\\\[\]_*`])', '\$1'
    }
    return $Address -match '[()\s]' ? "[$Label](<$Address>)" : "[$Label]($Address)"
}
