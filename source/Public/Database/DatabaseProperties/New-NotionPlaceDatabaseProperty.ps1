function New-NotionPlaceDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for a place.

    .DESCRIPTION
        The New-NotionPlaceDatabaseProperty function makes the definition of a property (column) of the type "place".
        Its values are coordinates with an optional name and address. Notion cannot turn a property of this type
        into another type, or another one into this.
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .OUTPUTS
        [notion_place_database_property]

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "My property" -Property (New-NotionPlaceDatabaseProperty)

        Adds the property to a database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_place_database_property])]
    param ()

    return [notion_place_database_property]::new()
}
