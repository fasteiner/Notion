BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionUrlDatabaseProperty' {
    It 'Should make a property of the type url' {
        $property = New-NotionUrlDatabaseProperty

        $property | Should -BeOfType 'notion_url_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"url":{}}'
    }
}
