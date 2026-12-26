BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionEmailDatabaseProperty' {
    It 'Should make a property of the type email' {
        $property = New-NotionEmailDatabaseProperty

        $property | Should -BeOfType 'notion_email_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"email":{}}'
    }
}
