BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Measure-NotionMarkdownBlock' {
        It 'Should count <Count> lines: <Name>' -ForEach @(
            @{ Name = 'a text'; Count = 1; Line = @('a', 'b') }
            @{ Name = 'code'; Count = 3; Line = @('```', '', '```', 'b') }
            @{ Name = 'code without an end'; Count = 2; Line = @('```', 'a') }
            @{ Name = 'an item with a block in it'; Count = 3; Line = @('- a', '', '  b', '', 'c') }
            @{ Name = 'the same tag inside'; Count = 5; Line = @('<quote>', '<quote>', 'a', '</quote>', '</quote>', 'b') }
            @{ Name = 'a tag without an end'; Count = 1; Line = @('<quote>', 'a') }
            @{ Name = 'code with a line break in a text'; Count = 2; Line = @('<code>a', 'b</code>', 'c') }
        ) {
            Measure-NotionMarkdownBlock -Line $Line -Index 0 | Should -Be $Count
        }
    }
}
