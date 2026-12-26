BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionCheckboxDatabaseProperty' {
    It 'Should make a property of the type checkbox' {
        $property = New-NotionCheckboxDatabaseProperty

        $property | Should -BeOfType 'notion_checkbox_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"checkbox":{}}'
    }
}
