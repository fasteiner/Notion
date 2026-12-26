BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'notion_page_markdown' {
    It 'Should read the answer of Notion' {
        $answer = @'
{"object":"page_markdown","id":"b55c9c91-384d-452b-81db-d1ef79372b75","markdown":"# Title\n\nText",
 "truncated":true,"unknown_block_ids":["a1","a2"],"warnings":[{"message":"m"}]}
'@ | ConvertFrom-Json

        $result = [notion_page_markdown]::ConvertFromObject($answer)

        $result.id | Should -Be 'b55c9c91-384d-452b-81db-d1ef79372b75'
        $result.markdown | Should -Be "# Title`n`nText"
        $result.truncated | Should -BeTrue
        $result.unknown_block_ids | Should -Be 'a1', 'a2'
        $result.warnings[0].message | Should -Be 'm'
        "$result" | Should -Be $result.markdown
    }

    It 'Should have empty lists when Notion sends none' {
        $result = [notion_page_markdown]::ConvertFromObject([pscustomobject]@{ id = 'p'; markdown = '' })

        $result.truncated | Should -BeFalse
        $result.unknown_block_ids.Count | Should -Be 0
        $result.warnings.Count | Should -Be 0
    }

    It 'Should keep an object of its own and return nothing for nothing' {
        $own = [notion_page_markdown]::new('p', 'text')

        [object]::ReferenceEquals([notion_page_markdown]::ConvertFromObject($own), $own) | Should -BeTrue
        [notion_page_markdown]::ConvertFromObject($null) | Should -BeNullOrEmpty
    }
}
