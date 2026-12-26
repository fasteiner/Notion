function New-NotionFormulaDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for a formula.

    .DESCRIPTION
        The New-NotionFormulaDatabaseProperty function makes the definition of a property (column) of the type "formula".
        Notion calculates its value for every entry.
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .PARAMETER Expression
        The formula as it is written in Notion.

    .OUTPUTS
        [notion_formula_database_property]

    .EXAMPLE
        New-NotionFormulaDatabaseProperty -Expression 'prop("Price") * 2'

        Makes a property that shows twice the price. Single quotes keep the double quotes of the formula.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_formula_database_property])]
    param (
        [Parameter(Mandatory = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$Expression
    )

    return [notion_formula_database_property]::new($Expression)
}
