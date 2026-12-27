BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'ConvertFrom-NotionMarkdownBlock' {
        BeforeEach { $lost = [System.Collections.Generic.HashSet[string]]::new() }

        It 'Should put an empty line between blocks, but not between items' {
            ConvertFrom-NotionMarkdownBlock -Line 'a', '', '- b', '- c', '', '1. d' -Lost $lost | Should -BeExactly "a`n`n- b`n- c`n`n1. d"
        }

        It 'Should count the items of a numbered list' {
            ConvertFrom-NotionMarkdownBlock -Line '<li>', 'a', '</li>', '<li>', 'b', '</li>' -Numbered -Lost $lost | Should -BeExactly "1. a`n2. b"
        }
    }
}
