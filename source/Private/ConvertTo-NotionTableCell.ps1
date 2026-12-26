function ConvertTo-NotionTableCell
{
    <#
    .SYNOPSIS
        Converts a value into the content of a table cell.

    .DESCRIPTION
        Texts stay as they are, and so does rich text, also in the form of the API with or without its type.
        $null becomes an empty text, every other value its text.
        A list of plain values becomes one text, separated by commas.

    .PARAMETER Value
        The value of the cell, of any type.

    .EXAMPLE
        ConvertTo-NotionTableCell -Value 3.5
    #>
    [CmdletBinding()]
    [OutputType([string], [rich_text], [rich_text[]], [object[]])]
    param (
        [Parameter(Mandatory)]
        [AllowNull()]
        [AllowEmptyString()]
        [AllowEmptyCollection()]
        [object]$Value
    )

    if ($null -eq $Value)
    {
        return ''
    }
    if ($Value -is [System.Collections.IList])
    {
        if (@($Value).Where({ [rich_text]::IsRichText($_) }))
        {
            return , [rich_text]::ConvertFromObjects($Value)
        }
        return @($Value).ForEach({ [rich_text]::FormatValue($_) }) -join ', '
    }
    if ([rich_text]::IsRichText($Value))
    {
        return [rich_text]::ConvertFromObject($Value)
    }
    return [rich_text]::FormatValue($Value)
}
