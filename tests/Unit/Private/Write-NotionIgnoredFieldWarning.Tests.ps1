BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Write-NotionIgnoredFieldWarning' {
    It 'Should warn about <Field> in <Name>' -ForEach @(
        @{ Name = 'a date'; Field = 'date.finish'; Value = @{ date = @{ start = '2026-01-01'; finish = '2026-02-01' } } }
        @{ Name = 'an object'; Field = 'date.finish'; Value = [pscustomobject]@{ type = 'date'; date = [pscustomobject]@{ start = '2026-01-01'; finish = '2026-02-01' } } }
        @{ Name = 'a select'; Field = 'select.colour'; Value = @{ select = @{ name = 'A'; colour = 'red' } } }
        @{ Name = 'an entry of a multi-select'; Field = 'multi_select.colour'; Value = @{ multi_select = @(@{ name = 'A' }, @{ name = 'B'; colour = 'red' }) } }
        @{ Name = 'a text'; Field = 'rich_text.bold'; Value = @{ rich_text = @(@{ type = 'text'; text = @{ content = 'a' }; bold = $true }) } }
        @{ Name = 'the format of a text'; Field = 'rich_text.annotations.fat'; Value = @{ rich_text = @(@{ type = 'text'; text = @{ content = 'a' }; annotations = @{ fat = $true } }) } }
    ) {
        InModuleScope Notion -Parameters @{ Value = $Value; Field = $Field } {
            param ($Value, $Field)
            $output = & { $null = [PagePropertiesBase]::ConvertFromObject($Value) } 3>&1
            @($output) | Should -HaveCount 1
            "$output" | Should -BeLike "*'$Field'*not known*"
        }
    }

    Context 'A single entry instead of a list: <Name>' -ForEach @(
        @{ Name = 'multi-select'; Class = 'PagePropertiesBase'; Right = @{ multi_select = @{ name = 'A' } }; Wrong = @{ multi_select = @{ name = 'A'; colour = 'red' } }; Field = 'multi_select.colour' }
        @{ Name = 'title'; Class = 'PagePropertiesBase'; Right = @{ title = @{ text = @{ content = 'A' } } }; Wrong = @{ title = @{ text = @{ content = 'A' }; bold = $true } }; Field = 'title.bold' }
        @{ Name = 'text of a block'; Class = 'notion_block'; Right = @{ type = 'paragraph'; paragraph = @{ rich_text = @{ text = @{ content = 'A' } } } }; Wrong = @{ type = 'paragraph'; paragraph = @{ rich_text = @{ text = @{ content = 'A' }; bold = $true } } }; Field = 'paragraph.rich_text.bold' }
        @{ Name = 'child'; Class = 'notion_block'; Right = @{ type = 'toggle'; toggle = @{ rich_text = 'A'; children = @{ type = 'divider'; divider = @{} } } }; Wrong = @{ type = 'toggle'; toggle = @{ rich_text = 'A'; children = @{ type = 'to_do'; to_do = @{ rich_text = 'A'; done = $true } } } }; Field = 'to_do.done' }
        @{ Name = 'option'; Class = 'DatabasePropertiesBase'; Right = @{ select = @{ options = @{ name = 'A' } } }; Wrong = @{ select = @{ options = @{ name = 'A'; colour = 'red' } } }; Field = 'select.options.colour' }
        @{ Name = 'table cell'; Class = 'notion_block'; Right = @{ type = 'table_row'; table_row = @{ cells = @(, @(@{ text = @{ content = 'A' } })) } }; Wrong = @{ type = 'table_row'; table_row = @{ cells = @(, @(@{ text = @{ content = 'A' }; bold = $true })) } }; Field = 'table_row.cells.bold' }
    ) {
        It 'Should be silent when it is right, and warn once about a wrong field' {
            InModuleScope Notion -Parameters @{ Class = $Class; Right = $Right; Wrong = $Wrong; Field = $Field } {
                param ($Class, $Right, $Wrong, $Field)
                & { $null = ($Class -as [type])::ConvertFromObject($Right) } 3>&1 | Should -BeNullOrEmpty
                $output = @(& { $null = ($Class -as [type])::ConvertFromObject($Wrong) } 3>&1)
                $output | Should -HaveCount 1
                "$output" | Should -BeLike "*'$Field'*"
            }
        }
    }

    It 'Should be found in -WarningVariable of the command, and follow its -WarningAction' {
        Start-NotionTestServer
        try
        {
            Add-NotionTestResponse -Body @{ object = 'page'; id = 'p2'; properties = @{} }
            Add-NotionTestResponse -Body @{ object = 'page'; id = 'p2'; properties = @{} }
            $parameters = @{ Parent = @{ type = 'database_id'; database_id = 'd1' }; Title = 'A'; Properties = @{ Due = @{ date = @{ start = '2026-01-01'; finish = '2026-02-01' } } } }
            $output = New-NotionPage @parameters -WarningVariable warning -WarningAction SilentlyContinue 3>&1
            $warning | Should -HaveCount 1
            "$warning" | Should -BeLike "*'date.finish'*"
            @($output) | Should -HaveCount 1
            New-NotionPage @parameters -WarningAction Stop -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty
            "$problem" | Should -BeLike "*not created*'date.finish'*"
            @(Get-NotionTestRequest) | Should -HaveCount 1
        }
        finally { Stop-NotionTestServer }
    }

    It 'Should warn about a field of a database property' {
        $output = InModuleScope Notion { & { $null = [DatabasePropertiesBase]::ConvertFromObject(@{ select = @{ options = @(@{ name = 'A'; colour = 'red' }) } }) } 3>&1 }
        "$output" | Should -BeLike "*'select.options.colour'*"
    }

    It 'Should be silent for what Notion adds to <Name>' -ForEach @(
        @{ Name = 'a table'; Class = 'notion_block'; Value = @{ type = 'table'; table = @{ table_width = 1; merged_cells = @() } } }
        @{ Name = 'a relation, whose data source the module knows'; Class = 'DatabasePropertiesBase'; Value = @{ type = 'relation'; relation = @{ database_id = 'd1'; data_source_id = 's1'; type = 'single_property'; single_property = @{} } } }
    ) {
        InModuleScope Notion -Parameters @{ Class = $Class; Value = $Value } {
            param ($Class, $Value)
            & { $null = ($Class -as [type])::ConvertFromObject($Value) } 3>&1 | Should -BeNullOrEmpty
        }
    }

    It 'Should warn when <Name> would be lost' -ForEach @(
        @{ Name = 'the merged cells of a table'; Field = 'table.merged_cells'; Class = 'notion_block'; Value = @{ type = 'table'; table = @{ table_width = 1; merged_cells = @(@{ row = 0 }) } } }
    ) {
        $output = InModuleScope Notion -Parameters @{ Class = $Class; Value = $Value } {
            param ($Class, $Value)
            & { $null = ($Class -as [type])::ConvertFromObject($Value) } 3>&1
        }
        "$output" | Should -BeLike "*'$Field'*"
    }

    It 'Should warn about a field of a block once, also inside another block' {
        $output = InModuleScope Notion {
            & { $null = [notion_block]::ConvertFromObject(@{ type = 'toggle'; toggle = @{ rich_text = @(); children = @(@{ type = 'to_do'; to_do = @{ rich_text = @(); done = $true } }) } }) } 3>&1
        }
        @($output) | Should -HaveCount 1
        "$output" | Should -BeLike "*'to_do.done'*"
    }

    It 'Should be silent for <Name>' -ForEach @(
        @{ Name = 'known fields'; Value = @{ date = @{ start = '2026-01-01'; end = $null; time_zone = $null } } }
        @{ Name = 'a field that is null'; Value = @{ date = @{ start = '2026-01-01'; finish = $null } } }
        @{ Name = 'a value from Notion'; Value = @{ id = 'a%3D'; type = 'date'; date = @{ start = '2026-01-01'; new_field = 1 } } }
        @{ Name = 'a user from Notion'; Value = @{ people = @(@{ id = 'u1'; object = 'user'; new_field = 1 }) } }
        @{ Name = 'a plain value'; Value = @{ number = 5 } }
        @{ Name = 'an empty value'; Value = @{ date = $null } }
    ) {
        InModuleScope Notion -Parameters @{ Value = $Value } {
            param ($Value)
            & { $null = [PagePropertiesBase]::ConvertFromObject($Value) } 3>&1 | Should -BeNullOrEmpty
        }
    }
}
