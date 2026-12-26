BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionPhoneNumberDatabaseProperty' {
    It 'Should make a property of the type phone_number' {
        $property = New-NotionPhoneNumberDatabaseProperty

        $property | Should -BeOfType 'notion_phone_number_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"phone_number":{}}'
    }
}
