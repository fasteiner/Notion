function New-NotionPhoneNumberDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for a phone number.

    .DESCRIPTION
        The New-NotionPhoneNumberDatabaseProperty function makes the definition of a property (column) of the type "phone_number".
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .OUTPUTS
        [notion_phone_number_database_property]

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "My property" -Property (New-NotionPhoneNumberDatabaseProperty)

        Adds the property to a database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_phone_number_database_property])]
    param ()

    return [notion_phone_number_database_property]::new()
}
