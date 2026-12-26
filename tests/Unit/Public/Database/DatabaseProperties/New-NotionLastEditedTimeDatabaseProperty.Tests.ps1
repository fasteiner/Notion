BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionLastEditedTimeDatabaseProperty' {
    It 'Should make a property of the type last_edited_time' {
        $property = New-NotionLastEditedTimeDatabaseProperty

        $property | Should -BeOfType 'notion_last_edited_time_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"last_edited_time":{}}'
    }
}
