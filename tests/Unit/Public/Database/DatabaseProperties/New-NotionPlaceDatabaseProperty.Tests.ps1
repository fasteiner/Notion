BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionPlaceDatabaseProperty' {
    It 'Should make a property of the type place' {
        $property = New-NotionPlaceDatabaseProperty

        $property | Should -BeOfType 'notion_place_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"place":{}}'
    }
}
