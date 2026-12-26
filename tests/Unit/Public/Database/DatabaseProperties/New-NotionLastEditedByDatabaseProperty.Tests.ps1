BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionLastEditedByDatabaseProperty' {
    It 'Should make a property of the type last_edited_by' {
        $property = New-NotionLastEditedByDatabaseProperty

        $property | Should -BeOfType 'notion_last_edited_by_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"last_edited_by":{}}'
    }
}
