function New-NotionTitleDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for the title of the entry.

    .DESCRIPTION
        The New-NotionTitleDatabaseProperty function makes the definition of a property (column) of the type "title".
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.
        Every database has exactly one property of this type.

    .OUTPUTS
        [notion_title_database_property]

    .EXAMPLE
        New-NotionDatabase -Parent (Get-NotionPage -PageId $pageId) -Title "Tasks" -Properties @{ Name = New-NotionTitleDatabaseProperty }

        Creates a database with this property.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_title_database_property])]
    param ()

    return [notion_title_database_property]::new()
}
