BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'ConvertFrom-NotionMarkdownInline' {
        BeforeEach { $lost = [System.Collections.Generic.HashSet[string]]::new() }

        It 'Should use the given line break' {
            ConvertFrom-NotionMarkdownInline -Text 'a<br />b' -LineBreak '<br>' -Lost $lost | Should -BeExactly 'a<br>b'
        }

        It 'Should keep a tag without an end, and its text' {
            ConvertFrom-NotionMarkdownInline -Text 'a <b>b <i>c</i>' -Lost $lost | Should -BeExactly 'a <b>b *c*'
        }
    }
}
