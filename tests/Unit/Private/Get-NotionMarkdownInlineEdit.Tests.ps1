BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Get-NotionMarkdownInlineEdit' {
        It 'Should find the changes within a text that is formatted' {
            $text = '**a $ b**'
            $part = @((Read-NotionPlainMarkdown -Text $text)[0].Inline)[0]
            $edit = Get-NotionMarkdownInlineEdit -Inline $part -Source $text -Quote 0
            $edit.Start | Should -Be 4
            $edit.Text | Should -BeExactly '\'
        }
    }
}
