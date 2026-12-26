BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionCreatedTimeDatabaseProperty' {
    It 'Should make a property of the type created_time' {
        $property = New-NotionCreatedTimeDatabaseProperty

        $property | Should -BeOfType 'notion_created_time_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"created_time":{}}'
    }
}
