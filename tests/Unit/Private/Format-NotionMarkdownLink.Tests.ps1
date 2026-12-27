BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Format-NotionMarkdownLink' {
        It 'Should write <Expected>' -ForEach @(
            @{ Label = 'a'; Address = 'https://example.com'; Expected = '[a](https://example.com)' }
            @{ Label = ''; Address = 'https://example.com'; Expected = '<https://example.com>' }
            @{ Label = 'Ada'; Address = 'user://1'; Expected = 'Ada' }
            @{ Label = 'a'; Address = $null; Expected = 'a' }
        ) {
            Format-NotionMarkdownLink -Label $Label -Address $Address | Should -BeExactly $Expected
        }
    }
}
