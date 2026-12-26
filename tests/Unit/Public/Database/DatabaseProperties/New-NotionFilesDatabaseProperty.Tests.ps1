BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionFilesDatabaseProperty' {
    It 'Should make a property of the type files' {
        $property = New-NotionFilesDatabaseProperty

        $property | Should -BeOfType 'notion_files_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"files":{}}'
    }
}
