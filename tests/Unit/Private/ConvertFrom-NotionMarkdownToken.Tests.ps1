BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'ConvertFrom-NotionMarkdownToken' {
        It 'Should escape what would begin a block after a line break: <Text>' -ForEach @(
            @{ Text = '# a'; Expected = "\`n\" }
            @{ Text = 'a'; Expected = "\`n" }
        ) {
            [regex]::Match('<br />', '(?<break><br />)') | ForEach-Object {
                ConvertFrom-NotionMarkdownToken -Match $_ -LineBreak "\`n" -After $Text | Should -BeExactly $Expected
            }
        }

        It 'Should leave a new line alone where there is none' {
            $match = [regex]::Match('<br />', '(?<break><br />)')
            ConvertFrom-NotionMarkdownToken -Match $match -LineBreak ' ' -After '# a' | Should -BeExactly ' '
        }
    }
}
