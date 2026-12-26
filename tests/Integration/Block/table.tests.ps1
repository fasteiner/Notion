BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Table blocks on a Notion page' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
    BeforeAll {
        $livePage = New-NotionTestPage
        $tableData = @(
            [pscustomobject]@{ Name = 'Person'; Methods = 'Greet()' },
            [pscustomobject]@{ Name = 'Car'; Methods = 'Start(), Stop()' }
        )
        $table = New-NotionTableBlock -TableData $tableData -has_column_header -NoPivot
        $page = New-NotionPage -parent_obj (New-NotionParent -Type 'page_id' -Id $livePage.id) -Title 'Table' -children @($table)
        $blocks = @(Get-NotionPageChildren -PageId $page.id)
    }

    AfterAll { Remove-NotionTestPage }

    It 'Should read the table back' {
        $blocks | Should -HaveCount 1
        $blocks[0] | Should -BeOfType 'notion_table_block'
        $blocks[0].table.table_width | Should -Be 2
        $blocks[0].table.has_column_header | Should -BeTrue
    }

    It 'Should keep the cells of every row' {
        $rows = @(Get-NotionBlockChildren -BlockId $blocks[0].id)

        $rows | Should -HaveCount 3
        $rows[1].table_row.cells[0][0].plain_text | Should -Be 'Person'
        $rows[2].table_row.cells[1][0].plain_text | Should -Be 'Start(), Stop()'
    }
}
