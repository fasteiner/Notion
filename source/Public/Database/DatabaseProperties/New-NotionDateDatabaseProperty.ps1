function New-NotionDateDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for a date.

    .DESCRIPTION
        The New-NotionDateDatabaseProperty function makes the definition of a property (column) of the type "date".
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .OUTPUTS
        [notion_date_database_property]

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "My property" -Property (New-NotionDateDatabaseProperty)

        Adds the property to a database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_date_database_property])]
    param ()

    return [notion_date_database_property]::new()
}
