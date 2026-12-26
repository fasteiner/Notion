class Table_structure
{
    [int] $table_width = 0
    [bool] $has_column_header = $false
    [bool] $has_row_header = $false
    [notion_table_row_block[]] $children

    Table_structure()
    {
    }

    Table_structure ([int] $table_width)
    {
        $this.table_width = $table_width
    }

    Table_structure ([int] $table_width, [bool] $has_column_header, [bool] $has_row_header)
    {
        $this.table_width = $table_width
        $this.has_column_header = $has_column_header
        $this.has_row_header = $has_row_header
    }


    # Notion needs the same number of cells in every row.
    addRow([notion_table_row_block] $row)
    {
        $count = $row.table_row.cells.Count
        if (-not $this.children -and $this.table_width -eq 0)
        {
            $this.table_width = $count
        }
        if ($count -ne $this.table_width)
        {
            throw [System.ArgumentException]::new("A row of this table needs $($this.table_width) cells, not $count.")
        }
        $this.children += $row
    }

    addRows([notion_table_row_block[]] $rows)
    {
        foreach ($row in $rows)
        {
            $this.addRow($row)
        }
    }


    static [Table_structure] ConvertFromObject($Value)
    {
        $Table_structure_Obj = [Table_structure]::new()
        $Table_structure_Obj.table_width = $Value.table_width
        $Table_structure_Obj.has_column_header = $Value.has_column_header
        $Table_structure_Obj.has_row_header = $Value.has_row_header
        foreach ($row in $Value.children)
        {
            $Table_structure_Obj.addRow([notion_block]::ConvertFromObject($row))
        }
        return $Table_structure_Obj
    }
}
class notion_table_block : notion_block
# https://developers.notion.com/reference/block#table
{
    [notion_blocktype] $type = "table"
    [Table_structure] $table

    # An empty table, its first row sets the width
    notion_table_block()
    {
        $this.table = [Table_structure]::new()
    }

    #Table with rowarray
    # notion_table_block::new(@([notion_table_row_block]::new(),[notion_table_row_block]::new()))
    notion_table_block ([notion_table_row_block[]] $rows)
    {
        $this.table = [Table_structure]::new()
        $this.table.addRows($rows)
    }

    #Table with rowarray and columnheader or rowheader
    # notion_table_block::new(@([notion_table_row_block]::new(),[notion_table_row_block]::new()), $true, $false)
    notion_table_block ([notion_table_row_block[]] $rows, [bool] $has_column_header, [bool] $has_row_header)
    {
        $this.table = [Table_structure]::new(0, $has_column_header, $has_row_header)
        $this.table.addRows($rows)
    }

    addRow([notion_table_row_block] $row)
    {
        $this.table.addRow($row)
    }


    static [notion_table_block] ConvertFromObject($Value)
    {
        $Table_Obj = [notion_table_block]::new()
        $Table_Obj.table = [Table_structure]::ConvertFromObject($Value.table)
        return $Table_Obj
    }
}
