BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Get-NotionPageChildren' {
    BeforeAll { Start-NotionTestServer }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'b1'; type = 'divider'; divider = @{} })
    }

    It 'Should read the blocks of the page' {
        $blocks = @(Get-NotionPageChildren -PageId 'p1')

        (Get-NotionTestRequest).Path | Should -Be '/v1/blocks/p1/children'
        $blocks | Should -HaveCount 1
        $blocks[0].id | Should -Be 'b1'
    }

    It 'Should take pages and ids from the pipeline' {
        Add-NotionTestList -Results @(@{ object = 'block'; id = 'b2'; type = 'divider'; divider = @{} })
        $page = InModuleScope Notion { $page = [notion_page]::new(); $page.id = 'p1'; $page }

        $blocks = $page, 'p2' | Get-NotionPageChildren

        (Get-NotionTestRequest).Path | Should -Be '/v1/blocks/p1/children', '/v1/blocks/p2/children'
        $blocks.id | Should -Be 'b1', 'b2'
    }
}
