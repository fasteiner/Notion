BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Remove-NotionMarkdownComment' {
        It 'Should turn <Text> into <Expected>' -ForEach @(
            @{ Text = '<!-- a --> x <!-- b --> y'; Expected = 'x  y' }
            @{ Text = "<!-- a -->`n# T"; Expected = "`n# T" }
            @{ Text = "- <!-- a --> x`n> <!-- b --> y"; Expected = "- x`n> y" }
            @{ Text = "<!--`na`n`nb`n-->`nx"; Expected = "`nx" }
            @{ Text = '`<!-- a -->` \<!-- b -->'; Expected = '`<!-- a -->` \<!-- b -->' }
            @{ Text = "``````html`n<!-- a -->`n``````"; Expected = "``````html`n<!-- a -->`n``````" }
            @{ Text = "a <!-- b`n`nc --> d"; Expected = "a <!-- b`n`nc --> d" }
        ) {
            Remove-NotionMarkdownComment -Text $Text | Should -BeExactly $Expected
        }
    }
}
