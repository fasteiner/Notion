function New-NotionTableRowBlock
{
    <#
    .SYNOPSIS
        Creates a table row block.

    .DESCRIPTION
        Creates the object of one row of a table. New-NotionTableBlock creates a whole table with its rows,
        a single row can be added to an existing table with Add-NotionBlock -BlockId.

    .PARAMETER CellData
        The cells: strings, other simple values or rich text objects.

    .EXAMPLE
        New-NotionTableRowBlock -CellData "Milk", 2 | Add-NotionBlock -BlockId $table.id

        Adds a row with two cells to a table.

    .OUTPUTS
        notion_table_row_block

    .LINK
        https://developers.notion.com/reference/block#table-rows
    #>
    [CmdletBinding()]
    [OutputType([notion_table_row_block])]
    param (
        [Parameter(Position = 0)]
        [Alias('data')]
        [object[]]$CellData
    )

    # An array inside the row stays one cell, a value that is no text becomes one
    $cells = @(foreach ($cell in $CellData)
        {
            , (ConvertTo-NotionTableCell -Value $cell)
        })
    [notion_table_row_block]::new($cells)
}
