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

    Context 'Blocks inside the blocks' {
        BeforeEach {
            # b1 > toggle > inner > deep, b1 > child page
            Clear-NotionTestServer
            $empty = @{ rich_text = @(); color = 'default' }
            Add-NotionTestList -Results @(
                @{ object = 'block'; id = 'toggle'; type = 'toggle'; has_children = $true; toggle = $empty }
                @{ object = 'block'; id = 'subpage'; type = 'child_page'; has_children = $true; child_page = @{ title = 'Sub' } }
            )
            Add-NotionTestList -Results @(@{ object = 'block'; id = 'inner'; type = 'toggle'; has_children = $true; toggle = $empty })
            Add-NotionTestList -Results @(@{ object = 'block'; id = 'deep'; type = 'paragraph'; paragraph = $empty })
        }

        It 'reads only the first level without a parameter' {
            $children = Get-NotionBlockChildren -BlockId 'b1'

            @(Get-NotionTestRequest) | Should -HaveCount 1
            $children[0].children | Should -BeNullOrEmpty
        }

        It 'reads all levels with -Recurse, but not the content of child pages' {
            $children = Get-NotionBlockChildren -BlockId 'b1' -Recurse

            (Get-NotionTestRequest).Path | Should -Be '/v1/blocks/b1/children', '/v1/blocks/toggle/children', '/v1/blocks/inner/children'
            $children.id | Should -Be 'toggle', 'subpage'
            $children[0].children.id | Should -Be 'inner'
            $children[0].children[0].children.id | Should -Be 'deep'
        }

        It 'reads <Depth> level(s) with -MaxDepth <Depth>' -ForEach @(@{ Depth = 1 }, @{ Depth = 2 }, @{ Depth = 3 }) {
            $null = Get-NotionBlockChildren -BlockId 'b1' -MaxDepth $Depth

            @(Get-NotionTestRequest) | Should -HaveCount $Depth
        }

        It 'refuses -Recurse together with -MaxDepth, and a depth of 0' {
            { Get-NotionBlockChildren -BlockId 'b1' -Recurse -MaxDepth 2 } | Should -Throw '*cannot be used together*'
            { Get-NotionBlockChildren -BlockId 'b1' -MaxDepth 0 } | Should -Throw
            @(Get-NotionTestRequest) | Should -HaveCount 0
        }
    }
}
