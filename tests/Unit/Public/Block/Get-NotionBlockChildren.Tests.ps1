BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Get-NotionBlockChildren' {
    BeforeAll { Start-NotionTestServer }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        Add-NotionTestList -Results @(
            @{ object = 'block'; id = 'c1'; type = 'paragraph'; paragraph = @{ rich_text = @(); color = 'default' } }
            @{ object = 'block'; id = 'c2'; type = 'divider'; divider = @{} }
        )
    }

    It 'Should return the children of <Case>' -ForEach @(
        @{ Case = 'an ID'; Call = { Get-NotionBlockChildren -BlockId 'b1' } }
        @{ Case = 'an ID by position'; Call = { Get-NotionBlockChildren 'b1' } }
        @{ Case = 'an ID from the pipeline'; Call = { 'b1' | Get-NotionBlockChildren } }
        @{ Case = 'a page from the pipeline'; Call = { [pscustomobject]@{ object = 'page'; id = 'b1' } | Get-NotionBlockChildren } }
        @{ Case = 'a block'; Call = { Get-NotionBlockChildren -Block (InModuleScope Notion { $b = [notion_divider_block]::new(); $b.id = 'b1'; $b }) } }
        @{ Case = 'a block from the pipeline'; Call = { InModuleScope Notion { $b = [notion_divider_block]::new(); $b.id = 'b1'; $b } | Get-NotionBlockChildren } }
    ) {
        $children = & $Call

        $children.id | Should -Be 'c1', 'c2'
        $children[0] | Should -BeOfType 'notion_paragraph_block'
        $request = Get-NotionTestRequest
        $request.Method | Should -Be 'GET'
        $request.Path | Should -Be '/v1/blocks/b1/children'
    }

    It 'Should return nothing for a block without children' {
        Clear-NotionTestServer
        Add-NotionTestList -Results @()

        Get-NotionBlockChildren -BlockId 'b1' | Should -BeNullOrEmpty
    }
}
