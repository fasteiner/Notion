BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionRichTextDatabaseProperty' {
    It 'Should make a property of the type rich_text' {
        $property = New-NotionRichTextDatabaseProperty

        $property | Should -BeOfType 'notion_rich_text_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"rich_text":{}}'
    }
}
