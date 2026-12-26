# Import Pester (test framework) – the module under test is imported in BeforeDiscovery
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop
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
        @{ Reason = "a formula without the type of its result"; Message = "*type of the result*"; Parameters = @{ Property = "A"; Type = "formula"; Operator = "equals"; Value = 1 } }
        @{ Reason = "a formula with an aggregation"; Message = "*Only a rollup*"; Parameters = @{ Property = "A"; Type = "formula"; Operator = "equals"; Value = 1; ResultType = "number"; Aggregation = "any" } }
        @{ Reason = "a rollup without the type of its result"; Message = "*A rollup filter needs*"; Parameters = @{ Property = "A"; Type = "rollup"; Operator = "equals"; Value = 1 } }
        @{ Reason = "an aggregation without a type"; Message = "*rolled up property*"; Parameters = @{ Property = "A"; Type = "rollup"; Operator = "equals"; Value = 1; Aggregation = "any" } }
        @{ Reason = "a result type for a plain property"; Message = "*has none*"; Parameters = @{ Property = "A"; Type = "number"; Operator = "equals"; Value = 1; ResultType = "number" } }
    ) {
        { New-NotionFilter @Parameters } | Should -Throw $Message
    }
}

Describe "New-NotionSort" {
    It "Should sort by a property, ascending" {
        New-NotionSort "Name" | ForEach-Object { $_.ToRequest() } | ConvertTo-Json -Compress | Should -BeExactly '{"property":"Name","direction":"ascending"}'
    }

    It "Should sort by a timestamp, descending" {
        (New-NotionSort -Timestamp last_edited_time -Descending).ToRequest() | ConvertTo-Json -Compress | Should -BeExactly '{"timestamp":"last_edited_time","direction":"descending"}'
    }

    It "Should take names from the pipeline" {
        ("A", "B" | New-NotionSort).property | Should -Be @("A", "B")
    }
}
