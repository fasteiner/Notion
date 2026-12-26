function New-NotionCreatedByDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for the user who created the entry.

    .DESCRIPTION
        The New-NotionCreatedByDatabaseProperty function makes the definition of a property (column) of the type "created_by".
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .OUTPUTS
        [notion_created_by_database_property]

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "My property" -Property (New-NotionCreatedByDatabaseProperty)

        Adds the property to a database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_created_by_database_property])]
    param ()

    return [notion_created_by_database_property]::new()
}
