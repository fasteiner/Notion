BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Read-NotionPlainMarkdown' {
        It 'Should read the blocks with their positions' {
            $document = Read-NotionPlainMarkdown -Text "# a`n`nb"
            $document | Should -HaveCount 2
            $document[1].Span.Start | Should -Be 5
        }

        It 'Should read an empty text' {
            $document = Read-NotionPlainMarkdown -Text ''
            @($document).Where({ $_ }) | Should -HaveCount 0
        }
    }
}
