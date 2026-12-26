BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

BeforeAll {
    function Read-Cells($Table) { foreach ($row in $Table.table.children) { ($row.table_row.cells | ForEach-Object { $_.plain_text -join '' }) -join '|' } }
}

# https://developers.notion.com/reference/block#table: table_width is needed, and every row has that many cells.
Describe 'The rows of a table' {
    It 'set the width of an empty table' {
        $table = [notion_table_block]::new()
        $table.addRow([notion_table_row_block]::new(@('a', 'b')))
        $table.addRow([notion_table_row_block]::new(@('c', 'd')))
        $table.table.table_width | Should -Be 2
        Read-Cells $table | Should -Be 'a|b', 'c|d'
    }

    It 'can be added to the structure, one and several' {
        $structure = [Table_structure]::new(2, $true, $false)
        $structure.addRow([notion_table_row_block]::new(@('a', 'b')))
        $structure.addRows(@([notion_table_row_block]::new(@('c', 'd')), [notion_table_row_block]::new(@('e', 'f'))))
        $structure.children.Count | Should -Be 3
        $structure.table_width | Should -Be 2
        $structure.has_column_header | Should -BeTrue
    }

    It 'are refused with another number of cells: <Case>' -ForEach @(
        @{ Case = 'added'; Code = { $table = [notion_table_block]::new(@([notion_table_row_block]::new(@('a', 'b')))); $table.addRow([notion_table_row_block]::new(@('c', 'd', 'e'))) } }
        @{ Case = 'given at once'; Code = { [notion_table_block]::new(@([notion_table_row_block]::new(@('a', 'b')), [notion_table_row_block]::new(@('c', 'd', 'e')))) } }
        @{ Case = 'given with headers'; Code = { [notion_table_block]::new(@([notion_table_row_block]::new(@('a', 'b')), [notion_table_row_block]::new(@('c', 'd', 'e'))), $true, $false) } }
    ) {
        $Code | Should -Throw '*2 cells*'
    }
}

Describe 'New-NotionTableBlock with rows as <Kind>' -ForEach @(
    @{ Kind = 'hashtables'; Rows = @{ A = 1; B = 2; C = 3 }, @{ A = 4; C = 6 }; Header = 'A|B|C' }
    @{ Kind = 'ordered hashtables'; Rows = [ordered]@{ A = 1; B = 2; C = 3 }, [ordered]@{ C = 6; A = 4 }; Header = 'A|B|C' }
) {
    It 'keeps the column of a value when another one is missing' {
        Read-Cells (New-NotionTableBlock -TableData $Rows -has_column_header) | Should -Be $Header, '1|2|3', '4||6'
    }
}

Describe 'New-NotionTableBlock with a column that only a later row has' {
    It 'keeps it' {
        Read-Cells (New-NotionTableBlock -TableData @{ A = 1 }, @{ A = 2; B = 3 } -has_column_header) | Should -Be 'A|B', '1|', '2|3'
    }
}
