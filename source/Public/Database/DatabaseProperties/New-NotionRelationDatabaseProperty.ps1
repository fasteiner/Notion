function New-NotionRelationDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for a relation to another database.

    .DESCRIPTION
        The New-NotionRelationDatabaseProperty function makes the definition of a property (column) of the type "relation".
        A relation of the type dual_property also appears in the other database.
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .PARAMETER DatabaseId
        The ID of the other database. A database can be piped in.

    .PARAMETER RelationType
        single_property (default): only this database shows the relation. dual_property: both databases show it.

    .PARAMETER SyncedPropertyId
        The ID of the matching property in the other database, for a relation that already exists.

    .PARAMETER SyncedPropertyName
        The name of the matching property in the other database, for a relation that already exists.

    .INPUTS
        [notion_database]

    .OUTPUTS
        [notion_relation_database_property]

    .EXAMPLE
        Get-NotionDatabase -DatabaseId $databaseId | New-NotionRelationDatabaseProperty

        Makes a relation to the piped database.

    .EXAMPLE
        New-NotionRelationDatabaseProperty -DatabaseId $databaseId -RelationType dual_property

        Makes a relation that also appears in the other database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_relation_database_property])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId,

        [Parameter()]
        [notion_database_relation_type]$RelationType = [notion_database_relation_type]::single_property,

        [Parameter()]
        [string]$SyncedPropertyId,

        [Parameter()]
        [string]$SyncedPropertyName
    )

    process
    {
        [notion_relation_database_property]::new($DatabaseId, $RelationType, $SyncedPropertyId, $SyncedPropertyName)
    }
}
