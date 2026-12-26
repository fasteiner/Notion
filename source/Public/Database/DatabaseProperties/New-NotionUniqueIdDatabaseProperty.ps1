function New-NotionUniqueIdDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for a unique ID.

    .DESCRIPTION
        The New-NotionUniqueIdDatabaseProperty function makes the definition of a property (column) of the type "unique_id".
        Notion numbers the entries, for example TASK-1 and TASK-2.
        A database can have only one property of this type.
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .PARAMETER Prefix
        The text in front of the number. Notion adds the hyphen itself.
        Each prefix can be used only once in a workspace. An empty text removes the prefix of an existing property.

    .OUTPUTS
        [notion_unique_id_database_property]

    .EXAMPLE
        New-NotionUniqueIdDatabaseProperty -Prefix "TASK"

        Makes a property that numbers the entries TASK-1, TASK-2 and so on.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_unique_id_database_property])]
    param (
        [Parameter(Position = 0)]
        [string]$Prefix
    )

    if ($PSBoundParameters.ContainsKey('Prefix'))
    {
        return [notion_unique_id_database_property]::new($Prefix)
    }
    # Without the structure no prefix is sent: an empty one would remove the prefix of an existing property
    $property = [notion_unique_id_database_property]::new()
    $property.unique_id = $null
    return $property
}
