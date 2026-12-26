function New-NotionCheckboxDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for a checkbox.

    .DESCRIPTION
        The New-NotionCheckboxDatabaseProperty function makes the definition of a property (column) of the type "checkbox".
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .OUTPUTS
        [notion_checkbox_database_property]

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "My property" -Property (New-NotionCheckboxDatabaseProperty)

        Adds the property to a database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_checkbox_database_property])]
    param ()

    return [notion_checkbox_database_property]::new()
}
