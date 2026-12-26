BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionUniqueIdDatabaseProperty' {
    It 'Should make a property with a prefix' {
        $property = New-NotionUniqueIdDatabaseProperty -Prefix 'TASK'

        $property | Should -BeOfType 'notion_unique_id_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"unique_id":{"prefix":"TASK"}}'
    }

    It 'Should make a property without a prefix' {
        (New-NotionUniqueIdDatabaseProperty).ToRequest() | ConvertTo-Json -Depth 9 -Compress | Should -BeExactly '{"unique_id":{}}'
        (New-NotionUniqueIdDatabaseProperty -Prefix '').ToRequest() | ConvertTo-Json -Depth 9 -Compress | Should -BeExactly '{"unique_id":{"prefix":null}}'
    }
}
