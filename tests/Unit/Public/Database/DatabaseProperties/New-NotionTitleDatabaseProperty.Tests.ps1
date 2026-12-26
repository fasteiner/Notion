BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionTitleDatabaseProperty' {
    It 'Should make a property of the type title' {
        $property = New-NotionTitleDatabaseProperty

        $property | Should -BeOfType 'notion_title_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"title":{}}'
    }
}
