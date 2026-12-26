BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule

    # The operators of https://developers.notion.com/reference/post-database-query-filter, with a value for each
    $text = 'contains', 'does_not_contain', 'does_not_equal', 'ends_with', 'equals', 'starts_with', 'is_empty', 'is_not_empty'
    $order = 'does_not_equal', 'equals', 'greater_than', 'greater_than_or_equal_to', 'less_than', 'less_than_or_equal_to'
    $list = 'contains', 'does_not_contain', 'is_empty', 'is_not_empty'
    $option = 'equals', 'does_not_equal', 'is_empty', 'is_not_empty'
    $date = 'after', 'before', 'equals', 'on_or_after', 'on_or_before', 'is_empty', 'is_not_empty', 'next_month', 'next_week', 'next_year',
    'past_month', 'past_week', 'past_year', 'this_week'
    $documented = @(
        @{ Type = 'checkbox'; Value = $true; Operators = 'equals', 'does_not_equal' }
        @{ Type = 'date'; Value = '2023-02-08'; Operators = $date }
        @{ Type = 'files'; Value = $null; Operators = 'is_empty', 'is_not_empty' }
        @{ Type = 'multi_select'; Value = 'Marketing'; Operators = $list }
        @{ Type = 'number'; Value = 42; Operators = $order + 'is_empty', 'is_not_empty' }
        @{ Type = 'people'; Value = 'me'; Operators = $list }
        @{ Type = 'relation'; Value = '6c574cee-ca68-41c8-86e0-1b9e992689fb'; Operators = $list }
        @{ Type = 'rich_text'; Value = 'Moved to Q2'; Operators = $text }
        @{ Type = 'select'; Value = 'This week'; Operators = $option }
        @{ Type = 'status'; Value = 'Backlog'; Operators = $option }
        @{ Type = 'verification'; Value = 'verified'; Operators = 'status', 'does_not_equal' }
        @{ Type = 'unique_id'; Value = 42; Operators = $order }
    )
    $conditions = foreach ($entry in $documented)
    {
        foreach ($operator in $entry.Operators)
        {
            $sent = if ($operator -match '^is_') { $true } elseif ($operator -match '^(this|past|next)_') { @{} } else { $entry.Value }
            @{ Type = $entry.Type; Operator = $operator; Sent = $sent }
        }
    }
}

InModuleScope -ModuleName Notion -Parameters @{ Documented = $documented; Conditions = $conditions } {
    param ($Documented, $Conditions)

    Describe 'A filter for <Type>' -ForEach $documented {
        It 'has the operators of the documentation and no others' {
            [notion_property_filter]::operators[$Type] | Sort-Object | Should -Be ($Operators | Sort-Object)
        }
    }

    Describe 'A filter with <Type> <Operator>' -ForEach $conditions {
        It 'is read and sent unchanged' {
            $json = @{ property = 'Column'; $Type = @{ $Operator = $Sent } } | ConvertTo-Json -Depth 5
            $request = [notion_filter]::ConvertFromObject(($json | ConvertFrom-Json)).ToRequest()
            $request['property'] | Should -Be 'Column'
            $request[$Type].Keys | Should -Be $Operator
            $request[$Type][$Operator] | ConvertTo-Json -Compress | Should -BeExactly ($Sent | ConvertTo-Json -Compress)
        }
    }

    Describe 'A property filter' {
        It 'refuses <Case>' -ForEach @(
            @{ Case = 'a type without a filter'; Code = { [notion_property_filter]::new('A', 'button', 'is_empty', $null) }; Message = '*no filter*button*' }
            @{ Case = 'an unknown aggregation'; Code = { [notion_property_filter]::new('A', 'rollup', 'some', 'number', 'equals', 1) }; Message = '*any, every or none*some*' }
            @{ Case = 'an unknown timestamp'; Code = { [notion_property_filter]::ForTimestamp('deleted_time', 'equals', 'today') }; Message = '*created_time or last_edited_time*' }
            @{ Case = 'a truth value as a number'; Code = { [notion_property_filter]::new('A', 'number', 'equals', $true) }; Message = '*not a number*' }
            @{ Case = 'an object as a number'; Code = { [notion_property_filter]::new('A', 'number', 'equals', @{ a = 1 }) }; Message = '*not a number*' }
            @{ Case = 'a condition without a property'; Code = { [notion_filter]::ConvertFromObject(@{ checkbox = @{ equals = $true } }) }; Message = '*property*' }
            @{ Case = 'a date that is none'; Code = { [notion_property_filter]::new('A', 'date', 'equals', 'soon') }; Message = "*'soon'*" }
            @{ Case = 'a date in another notation'; Code = { [notion_property_filter]::new('A', 'date', 'equals', '08.02.2023') }; Message = "*'08.02.2023'*" }
            @{ Case = 'a day that does not exist'; Code = { [notion_property_filter]::new('A', 'date', 'equals', '2023-02-30') }; Message = "*'2023-02-30'*" }
        ) {
            $Code | Should -Throw $Message
        }

        It 'takes the date <Value> as it is' -ForEach @(
            foreach ($value in 'today', 'tomorrow', 'yesterday', 'one_week_ago', 'one_week_from_now', 'one_month_ago', 'one_month_from_now',
                '2023-02-08', '2023-02-08T09:00:00Z', '2023-02-08T09:00:00.000+02:00') { @{ Value = $value } }
        ) {
            [notion_property_filter]::new('Due', 'date', 'after', $Value).value | Should -BeExactly $Value
        }

        It 'sends a [DateTimeOffset] with its offset' {
            $time = [System.DateTimeOffset]::new(2023, 2, 8, 9, 0, 0, [timespan]::FromHours(-7))
            [notion_property_filter]::new('Due', 'date', 'after', $time).value | Should -BeExactly '2023-02-08T09:00:00.000-07:00'
        }

        It 'sends a time without an offset as the local time, given as <Kind>' -ForEach @(@{ Kind = 'text'; Value = '2023-02-08T09:00:00' }, @{ Kind = '[datetime]'; Value = [datetime]::new(2023, 2, 8, 9, 0, 0) }) {
            # Notion reads a time without an offset as UTC, here it is the local time.
            $sent = [notion_property_filter]::new('Due', 'date', 'after', $Value).value
            $sent | Should -Match '^2023-02-08T09:00:00\.000[+-]\d\d:\d\d$'
            [System.DateTimeOffset]::Parse($sent).UtcDateTime | Should -Be ([datetime]::new(2023, 2, 8, 9, 0, 0, [DateTimeKind]::Local).ToUniversalTime())
        }

        It 'keeps the case of names and values' {
            $filter = [notion_property_filter]::new('Due Date', 'Rich_Text', 'Contains', 'ABC').ToRequest()
            $filter['property'] | Should -BeExactly 'Due Date'
            $filter.Keys | Should -BeExactly 'property', 'rich_text'
            $filter['rich_text']['contains'] | Should -BeExactly 'ABC'
        }

        It 'stays the same object when converted again' {
            $filter = [notion_property_filter]::new('A', 'number', 'equals', 1)
            [object]::ReferenceEquals([notion_filter]::ConvertFromObject($filter), $filter) | Should -BeTrue
        }
    }

    Describe 'A combined filter' {
        It 'refuses another operator' {
            { [notion_compound_filter]::new('not', @(@{ property = 'A'; checkbox = @{ equals = $true } })) } | Should -Throw "*'not'*"
        }
    }
}
