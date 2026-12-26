function New-NotionCreatedTimeDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for the time the entry was created.

    .DESCRIPTION
        The New-NotionCreatedTimeDatabaseProperty function makes the definition of a property (column) of the type "created_time".
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .OUTPUTS
        [notion_created_time_database_property]

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "My property" -Property (New-NotionCreatedTimeDatabaseProperty)

        Adds the property to a database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_created_time_database_property])]
    param ()

    return [notion_created_time_database_property]::new()
}
