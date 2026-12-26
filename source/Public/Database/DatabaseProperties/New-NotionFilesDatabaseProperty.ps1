function New-NotionFilesDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for files.

    .DESCRIPTION
        The New-NotionFilesDatabaseProperty function makes the definition of a property (column) of the type "files".
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .OUTPUTS
        [notion_files_database_property]

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "My property" -Property (New-NotionFilesDatabaseProperty)

        Adds the property to a database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_files_database_property])]
    param ()

    return [notion_files_database_property]::new()
}
