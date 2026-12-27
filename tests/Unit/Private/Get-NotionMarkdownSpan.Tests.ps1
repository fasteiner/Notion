BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Get-NotionMarkdownSpan' {
        It 'Should find code, or what is asked for' {
            (Get-NotionMarkdownSpan -Text 'a `b` <i>').Start | Should -Be 2
            (Get-NotionMarkdownSpan -Text 'a `b` <i>' -Type 'HtmlInline').Start | Should -Be 6
        }
    }
}
