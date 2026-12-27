BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'ConvertFrom-NotionMarkdownTag' {
        BeforeEach { $lost = [System.Collections.Generic.HashSet[string]]::new() }

        It 'Should convert <Name>' -ForEach @(
            @{ Name = 'h2'; Attribute = @{}; Line = @('a', '', 'b'); Expected = "## a`n`nb" }
            @{ Name = 'todo'; Attribute = @{ checked = 'true' }; Line = @('a'); Expected = '- [x] a' }
            @{ Name = 'image'; Attribute = @{ source = 'https://example.com/a' }; Line = @('b'); Expected = '![b](https://example.com/a)' }
            @{ Name = 'equation'; Attribute = @{}; Line = @('x'); Expected = "`$`$`nx`n`$`$" }
            @{ Name = 'p'; Attribute = @{}; Line = @('    a'); Expected = 'a' }
        ) {
            ConvertFrom-NotionMarkdownTag -Name $Name -Attribute $Attribute -Line $Line -Marker '- ' -Lost $lost | Should -BeExactly $Expected
        }
    }
}
