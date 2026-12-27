BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Get-NotionMarkdownFenceEdit' {
        It 'Should write <Expected> for <Info>' -ForEach @(
            @{ Info = 'ps1'; Expected = 'powershell' }
            @{ Info = 'Python'; Expected = 'python' }
            @{ Info = '{.json}'; Expected = 'json' }
            @{ Info = 'what'; Expected = 'txt' }
        ) {
            $text = "``````$Info`na`n``````"
            (Get-NotionMarkdownFenceEdit -Block (Read-NotionPlainMarkdown -Text $text)[0] -Source $text).Text | Should -BeExactly "``````$Expected"
        }

        It 'Should change nothing for a name Notion knows' {
            $text = "``````powershell`na`n``````"
            Get-NotionMarkdownFenceEdit -Block (Read-NotionPlainMarkdown -Text $text)[0] -Source $text | Should -BeNullOrEmpty
        }
    }
}
