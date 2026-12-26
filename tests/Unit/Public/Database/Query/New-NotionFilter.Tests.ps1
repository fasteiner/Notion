BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "New-NotionFilter" {
    BeforeAll {
        function Get-Json($filter)
        {
            $filter.ToRequest() | ConvertTo-Json -Depth 20 -Compress
        }
    }

    It "Should create a condition on a property" {
        $filter = New-NotionFilter -Property "Done" -Type checkbox -Operator equals -Value $false
        $filter.GetType().Name | Should -Be "notion_property_filter"
        Get-Json $filter | Should -BeExactly '{"property":"Done","checkbox":{"equals":false}}'
    }

    It "Should take the parameters by position" {
        Get-Json (New-NotionFilter "Name" title contains "x") | Should -BeExactly '{"property":"Name","title":{"contains":"x"}}'
    }

    It "Should send operators in lower case" {
        Get-Json (New-NotionFilter "Name" title Contains "x") | Should -BeExactly '{"property":"Name","title":{"contains":"x"}}'
    }

    It "Should create a condition on a timestamp without a property" {
        Get-Json (New-NotionFilter -Timestamp created_time -Operator past_month) | Should -BeExactly '{"timestamp":"created_time","created_time":{"past_month":{}}}'
    }

    It "Should need no value for is_empty" {
        Get-Json (New-NotionFilter "Tag" select is_empty) | Should -BeExactly '{"property":"Tag","select":{"is_empty":true}}'
    }

    It "Should send several names as a list" {
        Get-Json (New-NotionFilter "Tag" select equals "A", "B") | Should -BeExactly '{"property":"Tag","select":{"equals":["A","B"]}}'
    }

    It "Should use the id of an object" {
        Get-Json (New-NotionFilter "Owner" people contains ([pscustomobject]@{ object = "user"; id = "abc" })) | Should -BeExactly '{"property":"Owner","people":{"contains":"abc"}}'
    }

    It "Should send a number in a text as a number" {
        Get-Json (New-NotionFilter "Count" number equals "42") | Should -Match '"equals":42(\.0)?}'
    }

    It "Should read a number in a text the same in every language" {
        $culture = [cultureinfo]::CurrentCulture
        try
        {
            [cultureinfo]::CurrentCulture = [cultureinfo]::new("de-AT")
            (New-NotionFilter "Count" number equals " 1.5 ").value | Should -Be 1.5
            (New-NotionFilter "Count" number equals "-2e3").value | Should -Be -2000
        }
        finally
        {
            [cultureinfo]::CurrentCulture = $culture
        }
    }

    It "Should send a day without a time as a day" {
        Get-Json (New-NotionFilter "Due" date equals ([datetime]::new(2024, 5, 1))) | Should -BeExactly '{"property":"Due","date":{"equals":"2024-05-01"}}'
    }

    It "Should send a local time with its offset" {
        $time = [datetime]::new(2024, 5, 1, 13, 30, 0)
        $sent = (New-NotionFilter "Due" date after $time).value
        $sent | Should -Match '^2024-05-01T13:30:00\.000[+-]\d\d:\d\d$'
        [System.DateTimeOffset]::Parse($sent).UtcDateTime | Should -Be $time.ToUniversalTime()
    }

    It "Should send midnight in UTC with its time" {
        (New-NotionFilter "Due" date after ([datetime]::new(2024, 5, 1, 0, 0, 0, [System.DateTimeKind]::Utc))).value | Should -BeExactly "2024-05-01T00:00:00.000+00:00"
    }

    It "Should send the start of a local day for a timestamp with its offset" {
        # Notion reads a day without a time as a day in UTC
        $day = [datetime]::new(2024, 5, 1)
        foreach ($filter in (New-NotionFilter -Timestamp created_time -Operator on_or_after -Value $day), (New-NotionFilter "Made" created_time on_or_after $day))
        {
            $filter.value | Should -Match '^2024-05-01T00:00:00\.000[+-]\d\d:\d\d$'
            [System.DateTimeOffset]::Parse($filter.value).UtcDateTime | Should -Be $day.ToUniversalTime()
        }
    }

    It "Should take a single value in a list" {
        Get-Json (New-NotionFilter "Owner" people contains @("abc")) | Should -BeExactly '{"property":"Owner","people":{"contains":"abc"}}'
    }

    It "Should create a condition on a formula" {
        Get-Json (New-NotionFilter "F" formula greater_than 5 -ResultType number) | Should -BeExactly '{"property":"F","formula":{"number":{"greater_than":5}}}'
    }

    It "Should create a condition on the values of a rollup" {
        Get-Json (New-NotionFilter "R" rollup contains "x" -Aggregation every -ResultType rich_text) | Should -BeExactly '{"property":"R","rollup":{"every":{"rich_text":{"contains":"x"}}}}'
    }

    It "Should combine filters and nest the combination" {
        $a = New-NotionFilter "A" checkbox equals $true
        $b = New-NotionFilter "B" checkbox equals $true
        $filter = New-NotionFilter -And $a, (New-NotionFilter -Or $a, $b)
        $filter.GetType().Name | Should -Be "notion_compound_filter"
        Get-Json $filter | Should -BeExactly '{"and":[{"property":"A","checkbox":{"equals":true}},{"or":[{"property":"A","checkbox":{"equals":true}},{"property":"B","checkbox":{"equals":true}}]}]}'
    }

    It "Should keep a combination of one filter a list" {
        Get-Json (New-NotionFilter -Or (New-NotionFilter "A" checkbox equals $true)) | Should -BeExactly '{"or":[{"property":"A","checkbox":{"equals":true}}]}'
    }

    It "Should take a hashtable of the API in a combination" {
        Get-Json (New-NotionFilter -And @{ property = "A"; checkbox = @{ equals = $true } }) | Should -BeExactly '{"and":[{"property":"A","checkbox":{"equals":true}}]}'
    }

    It "Should refuse <Reason>" -ForEach @(
        @{ Reason = "an operator the type does not have and name the possible ones"; Message = "*Possible: equals, does_not_equal*"; Parameters = @{ Property = "A"; Type = "checkbox"; Operator = "contains"; Value = $true } }
        @{ Reason = "a missing value"; Message = "*needs a value*is_empty*"; Parameters = @{ Property = "A"; Type = "title"; Operator = "equals" } }
        @{ Reason = "a text for a checkbox"; Message = "*`$true or `$false*"; Parameters = @{ Property = "A"; Type = "checkbox"; Operator = "equals"; Value = "false" } }
        @{ Reason = "a text for a number"; Message = "*'many' is not a number*"; Parameters = @{ Property = "A"; Type = "number"; Operator = "equals"; Value = "many" } }
        @{ Reason = "is_empty with `$false, which would find the opposite"; Message = "*is_not_empty*"; Parameters = @{ Property = "A"; Type = "select"; Operator = "is_empty"; Value = $false } }
        @{ Reason = "a value for a period"; Message = "*takes no value*"; Parameters = @{ Property = "A"; Type = "date"; Operator = "past_week"; Value = 5 } }
        @{ Reason = "several texts"; Message = "*one value*-Or*"; Parameters = @{ Property = "A"; Type = "rich_text"; Operator = "contains"; Value = "x", "y" } }
        @{ Reason = "several people"; Message = "*one value*-Or*"; Parameters = @{ Property = "A"; Type = "people"; Operator = "contains"; Value = "x", "y" } }
        @{ Reason = "several relations"; Message = "*one value*-Or*"; Parameters = @{ Property = "A"; Type = "relation"; Operator = "contains"; Value = "x", "y" } }
        @{ Reason = "a number with a comma"; Message = "*'1,5' is not a number*"; Parameters = @{ Property = "A"; Type = "number"; Operator = "equals"; Value = "1,5" } }
        @{ Reason = "a relation to an object without an id"; Message = "*no id*"; Parameters = @{ Property = "A"; Type = "relation"; Operator = "contains"; Value = @{ name = "x" } } }
        @{ Reason = "a person without an id"; Message = "*no id*"; Parameters = @{ Property = "A"; Type = "people"; Operator = "contains"; Value = [pscustomobject]@{ name = "x" } } }
        @{ Reason = "an option without a name"; Message = "*no name*"; Parameters = @{ Property = "A"; Type = "select"; Operator = "equals"; Value = @{ foo = "x" } } }
        @{ Reason = "a text condition with an object"; Message = "*text*"; Parameters = @{ Property = "A"; Type = "rich_text"; Operator = "equals"; Value = @{ foo = "x" } } }
        @{ Reason = "a formula without the type of its result"; Message = "*type of the result*"; Parameters = @{ Property = "A"; Type = "formula"; Operator = "equals"; Value = 1 } }
        @{ Reason = "a formula with an aggregation"; Message = "*Only a rollup*"; Parameters = @{ Property = "A"; Type = "formula"; Operator = "equals"; Value = 1; ResultType = "number"; Aggregation = "any" } }
        @{ Reason = "a rollup without the type of its result"; Message = "*A rollup filter needs*"; Parameters = @{ Property = "A"; Type = "rollup"; Operator = "equals"; Value = 1 } }
        @{ Reason = "an aggregation without a type"; Message = "*rolled up property*"; Parameters = @{ Property = "A"; Type = "rollup"; Operator = "equals"; Value = 1; Aggregation = "any" } }
        @{ Reason = "a result type for a plain property"; Message = "*has none*"; Parameters = @{ Property = "A"; Type = "number"; Operator = "equals"; Value = 1; ResultType = "number" } }
    ) {
        { New-NotionFilter @Parameters } | Should -Throw $Message
    }

    It "Should refuse a hashtable with is_empty = `$false, which would find the opposite" {
        { New-NotionFilter -And @{ property = "Tag"; select = @{ is_empty = $false } } } | Should -Throw "*is_not_empty*"
    }

    It "Should refuse to roll up <_>, which Notion does not take" -ForEach "title", "url", "email", "created_time" {
        { [notion_filter]::ConvertFromObject(@{ property = "R"; rollup = @{ any = @{ $_ = @{ is_empty = $true } } } }) } | Should -Throw "*rich_text*"
    }
}
