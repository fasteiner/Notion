function New-NotionRollupDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for a rollup.

    .DESCRIPTION
        The New-NotionRollupDatabaseProperty function makes the definition of a property (column) of the type "rollup".
        It summarizes a property of the entries that a relation points to.
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .PARAMETER RelationPropertyName
        The name of the relation property in the same database.

    .PARAMETER RollupPropertyName
        The name of the property in the related database that is summarized.

    .PARAMETER Function
        How the values are summarized, for example count, sum, average, max or show_original.

    .OUTPUTS
        [notion_rollup_database_property]

    .EXAMPLE
        New-NotionRollupDatabaseProperty -RelationPropertyName "Tasks" -RollupPropertyName "Hours" -Function sum

        Makes a property that adds up the hours of all related tasks.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_rollup_database_property])]
    param (
        [Parameter(Mandatory = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$RelationPropertyName,

        [Parameter(Mandatory = $true, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [string]$RollupPropertyName,

        [Parameter(Mandatory = $true, Position = 2)]
        [notion_rollup_function_type]$Function
    )

    return [notion_rollup_database_property]::new($RelationPropertyName, $RollupPropertyName, $Function)
}
