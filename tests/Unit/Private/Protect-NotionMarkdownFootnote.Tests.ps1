BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Protect-NotionMarkdownFootnote' {
        It 'Should escape a mark, but not in code or an address' {
            Protect-NotionMarkdownFootnote -Text 'a[^1] `[^2]` [^https://example.com]' | Should -BeExactly 'a\[^1] `[^2]` [^https://example.com]'
        }
    }
}
