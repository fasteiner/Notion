BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Format-NotionMarkdownItem' {
        BeforeEach { $lost = [System.Collections.Generic.HashSet[string]]::new() }

        It 'Should indent everything after the first line' {
            Format-NotionMarkdownItem -Marker '1. ' -Line 'a', '', '```', 'b', '', 'c', '```' -Lost $lost |
                Should -BeExactly "1. a`n`n   ```````n   b`n`n   c`n   ``````"
        }
    }
}
