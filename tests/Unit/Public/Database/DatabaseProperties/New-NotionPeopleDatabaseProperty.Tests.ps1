BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionPeopleDatabaseProperty' {
    It 'Should make a property of the type people' {
        $property = New-NotionPeopleDatabaseProperty

        $property | Should -BeOfType 'notion_people_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"people":{}}'
    }
}
