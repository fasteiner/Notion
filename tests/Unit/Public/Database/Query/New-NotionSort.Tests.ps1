BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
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
