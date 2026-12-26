BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Get-NotionCustomEmoji' {
    BeforeEach {
        Mock Invoke-NotionApiCall -ModuleName Notion {
            [pscustomobject]@{ id = '1'; name = 'bufo'; url = 'https://example.com/1.png' }
            [pscustomobject]@{ id = '2'; name = 'party'; url = 'https://example.com/2.png' }
        }
    }

    It 'Should list the custom emojis' {
        $emojis = @(Get-NotionCustomEmoji)

        $emojis.Count | Should -Be 2
        $emojis[0].GetType().Name | Should -Be 'notion_custom_emoji'
        $emojis[1].custom_emoji.id | Should -Be '2'
        $emojis[1].custom_emoji.name | Should -Be 'party'
        $emojis[1].custom_emoji.url | Should -Be 'https://example.com/2.png'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $uri -eq '/custom_emojis' -and $method -eq 'GET' -and $null -eq $QueryParameter -and -not $first
        }
    }

    It 'Should ask Notion for a name' {
        $null = Get-NotionCustomEmoji -Name 'bufo & co'

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $QueryParameter.name -eq 'bufo & co'
        }
    }

    It 'Should pass on First' {
        $null = Get-NotionCustomEmoji -First 1

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -ParameterFilter { $first -eq 1 }
    }

    It 'Should return nothing for an empty list or a failed call' {
        Mock Invoke-NotionApiCall -ModuleName Notion { }

        Get-NotionCustomEmoji | Should -BeNullOrEmpty
    }
}

Describe 'Icons of every type' {
    It 'Should read and send a custom emoji' {
        $json = '{"type":"custom_emoji","custom_emoji":{"id":"45ce454c-d427-4f53-9489-e5d0f3d1db6b","name":"bufo","url":"https://example.com/b.png"}}'
        $icon = [notion_icon]::ConvertFromObject(($json | ConvertFrom-Json))

        $icon.GetType().Name | Should -Be 'notion_custom_emoji'
        $sent = $icon | ConvertTo-Json -EnumsAsStrings | ConvertFrom-Json
        $sent.type | Should -Be 'custom_emoji'
        $sent.custom_emoji.id | Should -Be '45ce454c-d427-4f53-9489-e5d0f3d1db6b'
        @($sent.PSObject.Properties).Count | Should -Be 2
    }

    It 'Should read and send a native icon' {
        $icon = [notion_icon]::ConvertFromObject(('{"type":"icon","icon":{"name":"pizza","color":"blue"}}' | ConvertFrom-Json))

        $icon.GetType().Name | Should -Be 'notion_native_icon'
        $icon | ConvertTo-Json -Compress | ConvertFrom-Json | ConvertTo-Json -Compress |
            Should -Match '"icon":\{"name":"pizza","color":"blue"\}'
    }

    It 'Should keep an icon object as it is' {
        $icon = [notion_custom_emoji]::new('1', 'bufo', 'https://example.com/1.png')

        [object]::ReferenceEquals([notion_icon]::ConvertFromObject($icon), $icon) | Should -BeTrue
    }

    It 'Should keep the icon <Type> of a callout' -ForEach @(
        @{ Type = 'custom_emoji'; Icon = @{ type = 'custom_emoji'; custom_emoji = @{ id = '1' } }; Class = 'notion_custom_emoji' }
        @{ Type = 'external'; Icon = @{ type = 'external'; external = @{ url = 'https://example.com/i.png' } }; Class = 'notion_external_file' }
        @{ Type = 'emoji'; Icon = @{ type = 'emoji'; emoji = 'x' }; Class = 'notion_emoji' }
    ) {
        $read = [notion_callout_block]::ConvertFromObject([pscustomobject]@{
                callout = [pscustomobject]@{ rich_text = @(); icon = [pscustomobject]$Icon; color = 'default' }
            })

        $read.callout.icon.GetType().Name | Should -Be $Class
        [notion_callout_block]::new('text', [pscustomobject]$Icon, 'default').callout.icon.GetType().Name | Should -Be $Class
    }
}
