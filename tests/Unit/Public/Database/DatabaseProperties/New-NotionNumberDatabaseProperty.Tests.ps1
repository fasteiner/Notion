BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionNumberDatabaseProperty' {
    It 'Should use the format number by default' {
        $property = New-NotionNumberDatabaseProperty

        $property | Should -BeOfType 'notion_number_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"number":{"format":"number"}}'
    }

    It 'Should use the given format' {
        (New-NotionNumberDatabaseProperty -Format euro).ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"number":{"format":"euro"}}'
    }

    It 'Should refuse a format that does not exist' {
        { New-NotionNumberDatabaseProperty -Format 'bananas' } | Should -Throw
    }
}
