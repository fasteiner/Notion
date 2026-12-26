BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionFormulaDatabaseProperty' {
    It 'Should make a property with the expression' {
        $property = New-NotionFormulaDatabaseProperty -Expression 'prop("Price") * 2'

        $property | Should -BeOfType 'notion_formula_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"formula":{"expression":"prop(\"Price\") * 2"}}'
    }
}
