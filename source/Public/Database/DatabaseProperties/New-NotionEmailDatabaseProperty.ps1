function New-NotionEmailDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for an email address.

    .DESCRIPTION
        The New-NotionEmailDatabaseProperty function makes the definition of a property (column) of the type "email".
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .OUTPUTS
        [notion_email_database_property]

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "My property" -Property (New-NotionEmailDatabaseProperty)

        Adds the property to a database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_email_database_property])]
    param ()

    return [notion_email_database_property]::new()
}
