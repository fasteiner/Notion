BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "notion_icon Tests" {
    Context "Create method (single value)" {
        It "should return null when input is null" {
            $result = [notion_icon]::Create($null)
            $result | Should -BeNullOrEmpty
        }

        It "should return the same object if input is already a notion_icon" {
            $emoji = [notion_emoji]::new("🔥")
            $result = [notion_icon]::Create($emoji)
            $result | Should -Be $emoji
        }

        It "should create a notion_emoji from emoji string" {
            $result = [notion_icon]::Create("🎉")
            $result | Should -BeOfType [notion_emoji]
            $result.emoji | Should -Be "🎉"
        }

        It "should create a notion_external_file from URL string" {
            $url = "https://example.com/icon.png"
            $result = [notion_icon]::Create($url)
            $result | Should -BeOfType [notion_external_file]
            $result.external.url | Should -Be $url
        }

        It "should convert from object with type 'emoji'" {
            $mock = [PSCustomObject]@{
                type  = "emoji"
                emoji = "💡"
            }
            $result = [notion_icon]::Create($mock)
            $result | Should -BeOfType [notion_emoji]
            $result.emoji | Should -Be "💡"
        }

        It "should convert from object with type 'external'" {
            $mock = [PSCustomObject]@{
                type     = "external"
                external = @{ url = "https://example.com/icon.png" }
            }
            $result = [notion_icon]::Create($mock)
            $result | Should -BeOfType [notion_external_file]
            $result.external.url | Should -Be "https://example.com/icon.png"
        }

        It "should convert from object with type 'file'" {
            $mock = [PSCustomObject]@{
                type = "file"
                file = @{ url = "https://cdn.notion.so/icon.png"; expiry_time = (Get-Date).ToString("o") }
            }
            $result = [notion_icon]::Create($mock)
            $result | Should -BeOfType [notion_hosted_file]
            $result.file.url | Should -Be "https://cdn.notion.so/icon.png"
        }
    }

    Context "Create method (url + expiry)" {
        It "should create a notion_hosted_file when both url and expiry are provided" {
            $url = "https://cdn.notion.so/icon.png"
            $expiry = (Get-Date).AddHours(1)
            $result = [notion_icon]::Create($url, $expiry)
            $result | Should -BeOfType [notion_hosted_file]
            $result.file.url | Should -Be $url
        }

        It "should create a notion_external_file when only url is provided" {
            $url = "https://example.com/icon.png"
            $result = [notion_icon]::Create($url, $null)
            $result | Should -BeOfType [notion_external_file]
            $result.external.url | Should -Be $url
        }

        It "should throw when neither url nor expiry is provided" {
            { [notion_icon]::Create($null, $null) } | Should -Throw "*URL*"
        }
    }

    Context "ConvertFromObject method" {
        It "should return null when input is null" {
            $result = [notion_icon]::ConvertFromObject($null)
            $result | Should -BeNullOrEmpty
        }

        It "should convert emoji object" {
            $mock = [PSCustomObject]@{
                type  = "emoji"
                emoji = "📘"
            }
            $result = [notion_icon]::ConvertFromObject($mock)
            $result | Should -BeOfType [notion_emoji]
            $result.emoji | Should -Be "📘"
        }

        It "should convert external file object" {
            $mock = [PSCustomObject]@{
                type     = "external"
                external = @{ url = "https://example.com/icon.png" }
            }
            $result = [notion_icon]::ConvertFromObject($mock)
            $result | Should -BeOfType [notion_external_file]
            $result.external.url | Should -Be "https://example.com/icon.png"
        }

        It "should convert hosted file object" {
            $mock = [PSCustomObject]@{
                type = "file"
                file = @{ url = "https://cdn.notion.so/icon.png"; expiry_time = (Get-Date).ToString("o") }
            }
            $result = [notion_icon]::ConvertFromObject($mock)
            $result | Should -BeOfType [notion_hosted_file]
            $result.file.url | Should -Be "https://cdn.notion.so/icon.png"
        }

        It "should convert a custom emoji" {
            $value = '{"type":"custom_emoji","custom_emoji":{"id":"45ce454c-d427-4f53-9489-e5d0f3d1db6b","name":"bufo","url":"https://example.com/bufo.png"}}' | ConvertFrom-Json

            $result = [notion_icon]::ConvertFromObject($value)

            $result | Should -BeOfType [notion_custom_emoji]
            $result.custom_emoji.name | Should -Be "bufo"
        }

        It "should convert an icon of Notion" {
            $value = '{"type":"icon","icon":{"name":"pizza","color":"blue"}}' | ConvertFrom-Json

            $result = [notion_icon]::ConvertFromObject($value)

            $result | Should -BeOfType [notion_native_icon]
            $result.icon.name | Should -Be "pizza"
            $result.icon.color | Should -Be "blue"
        }

        It "should return an existing icon unchanged" {
            $icon = [notion_custom_emoji]::new("101", "cool", "https://example.com/cool.png")

            [object]::ReferenceEquals([notion_icon]::ConvertFromObject($icon), $icon) | Should -BeTrue
        }

        It "should recognize an icon without a type by its content: <Name>" -ForEach @(
            @{ Name = "emoji"; Class = "notion_emoji"; Value = @{ emoji = "💡" } }
            @{ Name = "custom_emoji"; Class = "notion_custom_emoji"; Value = @{ custom_emoji = @{ id = "101" } } }
            @{ Name = "icon"; Class = "notion_native_icon"; Value = @{ icon = @{ name = "pizza"; color = "blue" } } }
            @{ Name = "external"; Class = "notion_external_file"; Value = @{ external = @{ url = "https://example.com/icon.png" } } }
            @{ Name = "file"; Class = "notion_hosted_file"; Value = @{ file = @{ url = "https://example.com/icon.png"; expiry_time = "2026-12-27T10:00:00.000Z" } } }
        ) {
            [notion_icon]::ConvertFromObject($Value).GetType().Name | Should -Be $Class
            [notion_icon]::ConvertFromObject([PSCustomObject]$Value).GetType().Name | Should -Be $Class
        }

        It "should keep the address of an image without a type" {
            [notion_icon]::ConvertFromObject(@{ external = @{ url = "https://example.com/icon.png" } }).external.url | Should -Be "https://example.com/icon.png"
        }

        It "should refuse <Name>" -ForEach @(
            @{ Name = "a hashtable that is no icon"; Value = @{ foo = 1 } }
            @{ Name = "a number"; Value = 5 }
        ) {
            { [notion_icon]::ConvertFromObject($Value) } | Should -Throw "*icon*"
        }

        It "should keep an icon of an unknown type" {
            $value = '{"type":"sticker","sticker":{"id":"s1"}}' | ConvertFrom-Json

            $result = [notion_icon]::ConvertFromObject($value)

            $result.GetType().Name | Should -Be "notion_unsupported_icon"
            $result.type | Should -Be "unsupported"
            $result.original_type | Should -Be "sticker"
            $result.raw.sticker.id | Should -Be "s1"
            $result.ToRequest() | Should -BeNullOrEmpty
        }

        It "should treat links as external files" {
            $result = [notion_icon]::ConvertFromObject("https://example.com/icon.png")
            $result | Should -BeOfType [notion_external_file]
        }

        It "should handle emoji string as emoji" {
            $result = [notion_icon]::ConvertFromObject("📘")
            $result | Should -BeOfType [notion_emoji]
            $result.emoji | Should -Be "📘"
        }

    }
}
