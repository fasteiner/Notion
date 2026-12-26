function New-NotionTableBlock
{
    <#
    .SYNOPSIS
        Creates a table block with its rows.

    .DESCRIPTION
        Creates the object of a table block. Add-NotionBlock or New-NotionPage sends it to Notion.
        The data can be objects, hashtables or lists of cells. The property names of objects and the keys of hashtables
        become the header.

    .PARAMETER TableData
        The rows: objects, hashtables, or one list of cells per row.

    .PARAMETER HasColumnHeader
        The first row is a header. Set automatically for objects and hashtables.

    .PARAMETER HasRowHeader
        The first column is a header. Objects, hashtables and lists are turned by 90 degrees for this, see NoPivot.

    .PARAMETER NoPivot
        Keeps rows and columns as they are when HasRowHeader is used.

    .PARAMETER Empty
        Creates an empty table, without any rows.

    .EXAMPLE
        Get-Process | Select-Object -First 5 -Property Name, Id | New-NotionTableBlock

        Creates a table with the header Name, Id and five rows.

    .EXAMPLE
        New-NotionTableBlock -TableData @(@("Name", "Amount"), @("Milk", 2)) -HasColumnHeader

        Creates a table from lists of cells.

    .OUTPUTS
        notion_table_block

    .LINK
        https://developers.notion.com/reference/block#table
    #>
    [CmdletBinding(DefaultParameterSetName = 'TableData')]
    [OutputType([notion_table_block])]
    param (
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ParameterSetName = 'TableData')]
        [Alias('data')]
        [object]$TableData,

        [Parameter(ParameterSetName = 'TableData')]
        [Alias('has_column_header')]
        [switch]$HasColumnHeader,

        [Parameter(ParameterSetName = 'TableData')]
        [Alias('has_row_header')]
        [switch]$HasRowHeader,

        [Parameter(ParameterSetName = 'TableData')]
        [switch]$NoPivot,

        [Parameter(Mandatory, ParameterSetName = 'Empty')]
        [Alias('empty_table')]
        [switch]$Empty
    )

    begin
    {
        $items = [System.Collections.Generic.List[object]]::new()
    }

    process
    {
        if ($TableData -is [System.Collections.IList] -and -not $PSCmdlet.MyInvocation.ExpectingInput)
        {
            $items.AddRange([object[]]@($TableData))
        }
        elseif ($null -ne $TableData)
        {
            $items.Add($TableData)
        }
    }

    end
    {
        if ($Empty)
        {
            return [notion_table_block]::new()
        }
        if ($items.Count -eq 1 -and $items[0] -is [notion_table_block])
        {
            return $items[0]
        }
        if ($items.Count -eq 0 -or $items.Where({ $_ -is [string] -or $_ -is [ValueType] }))
        {
            Write-Error "A table needs objects, hashtables or lists of cells." -Category InvalidArgument -TargetObject $TableData -RecommendedAction "Pass one object, hashtable or list per row."
            return
        }

        $hasNames = $items[0] -isnot [System.Collections.IList]
        if ($hasNames)
        {
            if ($HasColumnHeader -and $HasRowHeader)
            {
                Write-Error "Objects and hashtables have one header, a table cannot have it in the first row and in the first column." -Category InvalidArgument -TargetObject $TableData -RecommendedAction "Use HasColumnHeader or HasRowHeader, or pass lists of cells."
                return
            }
            $HasColumnHeader = -not $HasRowHeader
            $rows = ConvertTo-NotionTableRowData -InputObject $items
        }
        else
        {
            $rows = @(foreach ($item in $items) { , [object[]]@($item) })
        }
        if ($HasRowHeader -and -not $HasColumnHeader -and -not $NoPivot)
        {
            $rows = Invoke-TransposeTable -InputObject $rows
        }
        $rowBlocks = @(foreach ($row in $rows)
            {
                New-NotionTableRowBlock -CellData $row
            })
        $block = [notion_table_block]::new($rowBlocks, $HasColumnHeader, $HasRowHeader)
        $block.SetNotGivenParameters($PSBoundParameters)
        $block
    }
}
