Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop
}

Describe "notion_table_row_block" {
    BeforeAll {
        # A cell is an array of rich text objects: three cells with one, two and no parts
        $json = @'
{
    "object": "block",
    "type": "table_row",
    "table_row": {
        "cells": [
            [ { "type": "text", "text": { "content": "column 1 content", "link": null }, "plain_text": "column 1 content", "href": null } ],
            [
                { "type": "text", "text": { "content": "plain ", "link": null }, "plain_text": "plain ", "href": null },
                { "type": "text", "text": { "content": "bold", "link": null }, "plain_text": "bold", "href": null,
                  "annotations": { "bold": true, "italic": false, "strikethrough": false, "underline": false, "code": false, "color": "default" } }
            ],
            []
        ]
    }
}
'@
    }

    Context "ConvertFromObject" {
        It "Should keep every cell and every part of a cell" {
            $row = [notion_block]::ConvertFromObject(($json | ConvertFrom-Json -Depth 20))

            $row | Should -BeOfType "notion_table_row_block"
            $row.table_row.cells.Count | Should -Be 3
            $row.table_row.cells[0][0].plain_text | Should -Be "column 1 content"
            $row.table_row.cells[1].Count | Should -Be 2
            $row.table_row.cells[1][1].plain_text | Should -Be "bold"
            $row.table_row.cells[1][1].annotations.bold | Should -BeTrue
            $row.table_row.cells[2].Count | Should -Be 0
        }

        It "Should survive the round trip from JSON to class to JSON" {
            $row = [notion_block]::ConvertFromObject(($json | ConvertFrom-Json -Depth 20))

            $result = $row | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -Depth 20

            $result.type | Should -Be "table_row"
            $result.table_row.cells.Count | Should -Be 3
            $result.table_row.cells[1].text.content | Should -Be @("plain ", "bold")
            $result.table_row.cells[2].Count | Should -Be 0
        }
    }

    Context "Constructor" {
        It "Should create an empty row" {
            [notion_table_row_block]::new().table_row.cells.Count | Should -Be 0
        }

        It "Should create one cell for each value" {
            $row = [notion_table_row_block]::new(@("a", 1, [long]2, [decimal]3, $true, [rich_text_text]::new("b")))

            $row.table_row.cells.ForEach({ $_[0].plain_text }) | Should -Be @("a", "1", "2", "3", "True", "b")
        }

        It "Should create one cell from an array of rich text" {
            $cell = @([rich_text_text]::new("a"), [rich_text_text]::new("b"))

            $row = [notion_table_row_block]::new(@($cell, "c"))

            $row.table_row.cells.Count | Should -Be 2
            $row.table_row.cells[0].plain_text | Should -Be @("a", "b")
        }

        It "Should keep empty cells, so that the columns do not move" {
            $row = [notion_table_row_block]::new(@("a", $null, "", "d"))

            $row.table_row.cells.Count | Should -Be 4
            $row.table_row.cells[1].Count | Should -Be 0
            $row.table_row.cells[2].Count | Should -Be 0
            $row.table_row.cells[3][0].plain_text | Should -Be "d"
        }

        It "Should copy an existing row without doubling its cells" {
            $row = [notion_table_row_block]::new(@("a", "b"))

            [notion_table_row_block]::new($row.table_row).table_row.cells.Count | Should -Be 2
        }

        It "Should not change the original when a cell is added to the copy" {
            $row = [notion_table_row_block]::new(@("a", "b"))
            $copy = [notion_table_row_block]::new($row.table_row)

            $copy.table_row.AddCell("c")

            $copy.table_row.cells.Count | Should -Be 3
            $row.table_row.cells.Count | Should -Be 2
        }

        It "Should throw for a cell it cannot read" {
            { [notion_table_row_block]::new(@("a", @{ foo = "bar" })) } | Should -Throw
        }
    }
}
