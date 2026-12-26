BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionCreatedByDatabaseProperty' {
    It 'Should make a property of the type created_by' {
        $property = New-NotionCreatedByDatabaseProperty

        $property | Should -BeOfType 'notion_created_by_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"created_by":{}}'
    }
}
