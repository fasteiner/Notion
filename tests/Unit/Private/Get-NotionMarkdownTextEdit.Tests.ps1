BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Get-NotionMarkdownTextEdit' {
        It 'Should leave an image of its own alone, and not one in a text' {
            foreach ($case in @{ Text = '![a](https://e.example/b)'; Count = 0 }, @{ Text = 'c ![a](https://e.example/b)'; Count = 1 })
            {
                $block = (Read-NotionPlainMarkdown -Text $case.Text)[0]
                @(Get-NotionMarkdownTextEdit -Block $block -Source $case.Text -Quote 0) | Should -HaveCount $case.Count
            }
        }
    }
}
