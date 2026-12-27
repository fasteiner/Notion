BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Get-NotionMarkdownEdit' {
        It 'Should return the changes with their positions' {
            $text = "a`n`nb`n==="
            $edits = @(Get-NotionMarkdownEdit -Container (Read-NotionPlainMarkdown -Text $text) -Source $text)
            $edits | Should -HaveCount 2
            $edits[0].Start | Should -Be 3
            $edits[0].Text | Should -BeExactly '# '
            $edits[1].Length | Should -Be 4
        }
    }
}
