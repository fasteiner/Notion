function New-NotionNumberDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for a number.

    .DESCRIPTION
        The New-NotionNumberDatabaseProperty function makes the definition of a property (column) of the type "number".
        The format decides how Notion shows the number.
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .PARAMETER Format
        The format of the number, for example number, percent, euro or dollar. The default is number.

    .OUTPUTS
        [notion_number_database_property]

    .EXAMPLE
        New-NotionNumberDatabaseProperty -Format euro

        Makes a property that shows its values in euros.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_number_database_property])]
    param (
        [Parameter(Position = 0)]
        [notion_database_property_format_type]$Format = [notion_database_property_format_type]::number
    )

    return [notion_number_database_property]::new(@{ format = $Format })
}
