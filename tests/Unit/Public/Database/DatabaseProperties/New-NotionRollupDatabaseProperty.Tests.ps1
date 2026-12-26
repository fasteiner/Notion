BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionRollupDatabaseProperty' {
    It 'Should make a rollup' {
        $property = New-NotionRollupDatabaseProperty -RelationPropertyName 'Tasks' -RollupPropertyName 'Hours' -Function sum

        $property | Should -BeOfType 'notion_rollup_database_property'
        $sent = $property.ToRequest() | ConvertTo-Json -Depth 9 -EnumsAsStrings | ConvertFrom-Json
        $sent.rollup.function | Should -Be 'sum'
        $sent.rollup.relation_property_name | Should -Be 'Tasks'
        $sent.rollup.rollup_property_name | Should -Be 'Hours'
    }

    It 'Should refuse a function that does not exist' {
        { New-NotionRollupDatabaseProperty -RelationPropertyName 'Tasks' -RollupPropertyName 'Hours' -Function 'guess' } | Should -Throw
    }
}
