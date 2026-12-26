BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionIcon' {
    It 'Should create an icon with name and color' {
        $icon = New-NotionIcon -Name 'pizza' -Color blue

        $icon | Should -BeOfType [notion_native_icon]
        $icon.icon.name | Should -Be 'pizza'
        $icon.icon.color | Should -Be 'blue'
    }

    It 'Should be gray without a color' {
        (New-NotionIcon 'pizza').icon.color | Should -Be 'gray'
    }

    It 'Should reject an unknown color and an empty name' {
        { New-NotionIcon -Name 'pizza' -Color turquoise } | Should -Throw
        { New-NotionIcon -Name '' } | Should -Throw
    }

    Context 'When the icon is used for a page' {
        BeforeAll { Start-NotionTestServer }
        AfterAll { Stop-NotionTestServer }

        It 'Should send the icon and read it back' {
            $answer = @{
                object = 'page'
                id     = 'p1'
                parent = @{ type = 'page_id'; page_id = 'p0' }
                icon   = @{ type = 'icon'; icon = @{ name = 'pizza'; color = 'blue' } }
            }
            Add-NotionTestResponse -Body $answer

            $page = New-NotionPage -parent_obj @{ type = 'page_id'; page_id = 'p0' } -Title 'Pizza' -Icon (New-NotionIcon 'pizza' -Color blue)

            $sent = (Get-NotionTestRequest).Body.icon
            $sent.type | Should -Be 'icon'
            $sent.icon.name | Should -Be 'pizza'
            $sent.icon.color | Should -Be 'blue'
            $page.icon | Should -BeOfType [notion_native_icon]
            $page.icon.icon.name | Should -Be 'pizza'
        }
    }
}
