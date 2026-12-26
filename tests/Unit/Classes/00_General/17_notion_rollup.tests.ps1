BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

# https://developers.notion.com/reference/page-property-values#rollup
Describe 'notion_rollup' {
    It 'is created as <Type> with <Case>' -ForEach @(
        @{ Type = 'number'; Case = 'a number'; Data = 3.7; Class = 'notion_rollup_number'; Read = { $_.number }; Expected = 3.7 }
        @{ Type = 'number'; Case = 'no number'; Data = $null; Class = 'notion_rollup_number'; Read = { $null -eq $_.number }; Expected = $true }
        @{ Type = 'date'; Case = 'a day'; Data = @{ start = '2026-09-15' }; Class = 'notion_rollup_date'; Read = { $_.date.start }; Expected = '2026-09-15' }
        @{ Type = 'date'; Case = 'no date'; Data = $null; Class = 'notion_rollup_date'; Read = { $null -eq $_.date }; Expected = $true }
        @{ Type = 'array'; Case = 'two values'; Data = @(@{ type = 'number'; number = 8 }, @{ type = 'number'; number = 5 }); Class = 'notion_rollup_array'; Read = { $_.array.number }; Expected = 8, 5 }
        @{ Type = 'array'; Case = 'no values'; Data = $null; Class = 'notion_rollup_array'; Read = { $_.array.Count }; Expected = 0 }
        @{ Type = 'incomplete'; Case = 'its empty object'; Data = @{}; Class = 'notion_rollup_incomplete'; Read = { $_.incomplete.Count }; Expected = 0 }
        @{ Type = 'unsupported'; Case = 'its empty object'; Data = @{}; Class = 'notion_rollup_unsupported'; Read = { $_.unsupported.Count }; Expected = 0 }
    ) {
        $rollup = [notion_rollup]::Create($Type, 'sum', $Data)
        $rollup.GetType().Name | Should -Be $Class
        $rollup.type | Should -Be $Type
        $rollup.function | Should -Be 'sum'
        $rollup | ForEach-Object $Read | Should -Be $Expected
    }

    It 'takes the type and the function as enum values, too' {
        $rollup = [notion_rollup]::Create([notion_rollup_type]::number, [notion_rollup_function_type]::sum, 5)
        $rollup.number | Should -Be 5
        $rollup.function | Should -Be 'sum'
        [notion_rollup_page_property]::new(@{ start = '2026-09-15' }, [notion_rollup_function_type]::latest_date, [notion_rollup_type]::date).rollup.date.start | Should -Be '2026-09-15'
    }

    It 'refuses <Case>' -ForEach @(
        @{ Case = 'an unknown type'; Type = 'text'; Function = 'sum' }
        @{ Case = 'an unknown function'; Type = 'number'; Function = 'summ' }
        @{ Case = 'no function'; Type = 'number'; Function = $null }
    ) {
        { [notion_rollup]::Create($Type, $Function, 5) } | Should -Throw
    }

    It 'reads an unfinished rollup' {
        $value = '{"id":"a","type":"rollup","rollup":{"type":"incomplete","incomplete":{},"function":"sum"}}' | ConvertFrom-Json
        [PagePropertiesBase]::ConvertFromObject($value).rollup.type | Should -Be 'incomplete'
    }

    It 'becomes a page property' {
        $property = [notion_rollup_page_property]::new(3.7, 'average', 'number')
        $property.rollup.number | Should -Be 3.7
        $property.rollup.function | Should -Be 'average'
    }

    It 'keeps the raw value of a function that is new' {
        $value = '{"id":"a","type":"rollup","rollup":{"type":"number","number":5,"function":"new_function"}}' | ConvertFrom-Json
        $property = [PagePropertiesBase]::ConvertFromObject($value)
        $property.original_type | Should -Be 'rollup'
        $property.raw.rollup.number | Should -Be 5
    }
}
