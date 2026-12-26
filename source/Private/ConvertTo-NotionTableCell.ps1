function ConvertTo-NotionTableCell
{
    <#
    .SYNOPSIS
        Converts a value into the content of a table cell.

    .DESCRIPTION
        Texts and rich text objects stay as they are. $null becomes an empty text, every other value its text.
        A list of plain values becomes one text, separated by commas.

    .PARAMETER Value
        The value of the cell, of any type.

    .EXAMPLE
        ConvertTo-NotionTableCell -Value 3.5
    #>
    [CmdletBinding()]
    [OutputType([string], [rich_text[]], [object[]])]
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
    $isRichText = { param ($item) $item -is [rich_text] -or ($item -is [System.Collections.IDictionary] -and $item.type) }
    if ($Value -is [System.Collections.IList])
    {
        if (@($Value).Where({ & $isRichText $_ }))
        {
            return , [rich_text]::ConvertFromObjects($Value)
        }
        return @($Value).ForEach({ [rich_text]::FormatValue($_) }) -join ', '
    }
    if (& $isRichText $Value)
    {
        return $Value
    }
    return [rich_text]::FormatValue($Value)
}
