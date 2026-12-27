BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope Notion {
    Describe 'Get-NotionMarkdownAttribute' {
        It 'Should read the attributes and their escaped characters' {
            $attribute = Get-NotionMarkdownAttribute -Text ' url="https://example.com/?a=1&amp;b=2" header-row="true"'
            $attribute['url'] | Should -BeExactly 'https://example.com/?a=1&b=2'
            $attribute['header-row'] | Should -Be 'true'
        }
    }
}
