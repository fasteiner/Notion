BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'ConvertFrom-NotionMarkdownTable' {
        BeforeEach { $lost = [System.Collections.Generic.HashSet[string]]::new() }

        It 'Should fill up rows that are too short' {
            $table = '<tr>', '<td>a</td>', '<td>b</td>', '</tr>', '<tr>', '<td>c</td>', '</tr>'
            ConvertFrom-NotionMarkdownTable -Attribute @{ 'header-row' = 'true' } -Line $table -Lost $lost | Should -BeExactly "| a | b |`n| --- | --- |`n| c |  |"
        }

        It 'Should name the colors of cells' {
            $null = ConvertFrom-NotionMarkdownTable -Attribute @{} -Line '<tr>', '<td color="red">a</td>', '</tr>' -Lost $lost
            $lost | Should -Be 'colors'
        }
    }
}
