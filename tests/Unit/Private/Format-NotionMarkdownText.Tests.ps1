BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Format-NotionMarkdownText' {
        BeforeEach { $lost = [System.Collections.Generic.HashSet[string]]::new() }

        It 'Should keep the tag where Markdown would not read the marks' {
            Format-NotionMarkdownText -Name b -Text '(a)' -Before 'x' -After 'y' -Lost $lost | Should -BeExactly '<b>(a)</b>'
            Format-NotionMarkdownText -Name b -Text '(a)' -Before 'x ' -After '.' -Lost $lost | Should -BeExactly '**(a)**'
        }

        It 'Should not mark an empty text' {
            Format-NotionMarkdownText -Name i -Text ' ' -Before '' -After '' -Lost $lost | Should -BeExactly ' '
        }
    }
}
