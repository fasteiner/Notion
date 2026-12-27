BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Split-NotionMarkdownTable' {
        It 'Should turn <Text> into <Expected>' -ForEach @(
            @{ Text = "x`n|a|b|`n|-|-|`n|1|2|`ny"; Expected = "x`n`n|a|b|`n|-|-|`n|1|2|`n`ny" }
            @{ Text = "x`na | b`n--- | ---`n1 | 2`ny`nz`n|c|`n|-|"; Expected = "x`n`na | b`n--- | ---`n1 | 2`n`ny`nz`n`n|c|`n|-|" }
            @{ Text = "- x`n  |a|b|`n  |-|-|`n- y"; Expected = "- x`n`n  |a|b|`n  |-|-|`n- y" }
            @{ Text = "- |a|b|`n  |-|-|"; Expected = "- |a|b|`n  |-|-|" }
            @{ Text = "> x`n> |a|b|`n> |-|-|`n> y"; Expected = "> x`n>`n> |a|b|`n> |-|-|`n>`n> y" }
            @{ Text = "x`n`n|a|b|`n|-|-|`n`ny"; Expected = "x`n`n|a|b|`n|-|-|`n`ny" }
            @{ Text = "|a|b|`n|---|---|`n|1|2|`n|-|-|`n|3|4|"; Expected = "|a|b|`n|---|---|`n|1|2|`n|-|-|`n|3|4|" }
            @{ Text = "|a|b|`n|---|---|`n|-|-|`n|3|4|"; Expected = "|a|b|`n|---|---|`n|-|-|`n|3|4|" }
            @{ Text = "|a|b|`n|---|---|`n|1|2|`n|---|---|`n|3|4|"; Expected = "|a|b|`n|---|---|`n|1|2|`n|---|---|`n|3|4|" }
            @{ Text = "x`n|a|b|`n|---|---|`n|-|-|`n|3|4|`ny"; Expected = "x`n`n|a|b|`n|---|---|`n|-|-|`n|3|4|`n`ny" }
            @{ Text = "x`n|a|b|`n|-|"; Expected = "x`n|a|b|`n|-|" }
            @{ Text = "``````txt`nx`n|a|b|`n|-|-|`ny`n``````"; Expected = "``````txt`nx`n|a|b|`n|-|-|`ny`n``````" }
        ) {
            Split-NotionMarkdownTable -Text $Text | Should -BeExactly $Expected
        }
    }
}
