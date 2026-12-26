BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'notion_native_icon class' {
    It 'Should survive the way from JSON to the class and back' {
        # https://developers.notion.com/reference/emoji-and-icon#icon
        $json = '{"type":"icon","icon":{"name":"pizza","color":"blue"}}'

        $icon = [notion_native_icon]::ConvertFromObject(($json | ConvertFrom-Json))

        $icon.icon.name | Should -Be 'pizza'
        $icon.icon.color | Should -Be 'blue'
        $icon.ToRequest() | ConvertTo-Json -Compress | Should -Be $json
    }

    It 'Should use the default color of Notion when there is none' {
        [notion_native_icon]::new('pizza').ToRequest() | ConvertTo-Json -Compress | Should -Be '{"type":"icon","icon":{"name":"pizza","color":"gray"}}'
    }

    It 'Should read a color that is new in Notion' {
        $icon = [notion_native_icon]::ConvertFromObject(@{ type = 'icon'; icon = @{ name = 'pizza'; color = 'turquoise' } })

        $icon.icon.color | Should -Be 'turquoise'
    }

    It 'Should return an existing icon unchanged' {
        $icon = [notion_native_icon]::new('pizza', 'red')

        [object]::ReferenceEquals([notion_native_icon]::ConvertFromObject($icon), $icon) | Should -BeTrue
    }

    It 'Should stay empty when there is no icon' {
        [notion_native_icon]::ConvertFromObject($null) | Should -BeNullOrEmpty
    }
}
