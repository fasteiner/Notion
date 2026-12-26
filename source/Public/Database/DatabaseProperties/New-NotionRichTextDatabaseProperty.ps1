function New-NotionRichTextDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for text.

    .DESCRIPTION
        The New-NotionRichTextDatabaseProperty function makes the definition of a property (column) of the type "rich_text".
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .OUTPUTS
        [notion_rich_text_database_property]

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "My property" -Property (New-NotionRichTextDatabaseProperty)

        Adds the property to a database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_rich_text_database_property])]
    param ()

    return [notion_rich_text_database_property]::new()
}
