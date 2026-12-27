BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'ConvertFrom-NotionMarkdownPart' {
        BeforeEach { $lost = [System.Collections.Generic.HashSet[string]]::new() }

        It 'Should leave a code block as it is' {
            ConvertFrom-NotionMarkdownPart -Line '```html', '<b>a</b>', '```' -Marker '- ' -Lost $lost | Should -BeExactly "``````html`n<b>a</b>`n``````"
        }

        It 'Should read a tag on one line' {
            ConvertFrom-NotionMarkdownPart -Line '<quote><b>a</b></quote>' -Marker '- ' -Lost $lost | Should -BeExactly '> **a**'
        }
    }
}
