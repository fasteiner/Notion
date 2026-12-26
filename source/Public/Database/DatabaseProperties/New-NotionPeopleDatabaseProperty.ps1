function New-NotionPeopleDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for people.

    .DESCRIPTION
        The New-NotionPeopleDatabaseProperty function makes the definition of a property (column) of the type "people".
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .OUTPUTS
        [notion_people_database_property]

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "My property" -Property (New-NotionPeopleDatabaseProperty)

        Adds the property to a database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_people_database_property])]
    param ()

    return [notion_people_database_property]::new()
}
