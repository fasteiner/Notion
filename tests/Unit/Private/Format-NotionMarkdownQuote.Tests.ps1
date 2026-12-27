BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Format-NotionMarkdownQuote' {
        It 'Should mark every line, without spaces at the end' {
            Format-NotionMarkdownQuote -Text "a`n`nb" | Should -BeExactly "> a`n>`n> b"
        }

        It 'Should return nothing for an empty quote' {
            Format-NotionMarkdownQuote -Text '' | Should -BeNullOrEmpty
        }
    }
}
