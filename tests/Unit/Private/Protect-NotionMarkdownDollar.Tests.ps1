BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Protect-NotionMarkdownDollar' {
        It 'Should turn <Text> into <Expected>' -ForEach @(
            @{ Text = '5 $ and 6 $'; Expected = '5 \$ and 6 $' }
            @{ Text = '1 $ 2 $ 3 $ and $x$'; Expected = '1 \$ 2 \$ 3 $ and $x$' }
            @{ Text = '$x$'; Expected = '$x$' }
        ) {
            Protect-NotionMarkdownDollar -Text $Text | Should -BeExactly $Expected
        }
    }
}
