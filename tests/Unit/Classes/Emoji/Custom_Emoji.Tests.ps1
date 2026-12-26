BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "notion_custom_emoji class" {
    It "Should create an instance with default constructor" {
        $notionEmoji = [notion_custom_emoji]::new()
        $notionEmoji.type         | Should -Be "custom_emoji"
        $notionEmoji.custom_emoji | Should -Be $null
    }

    It "Should create an instance with custom_emoji_structure" {
        $notionEmoji = [notion_custom_emoji]::new("789", "laugh", "https://example.com/laugh.png")
        $notionEmoji.custom_emoji.getType().Name | Should -Be "custom_emoji_structure"
        $notionEmoji.custom_emoji.id   | Should -Be "789"
        $notionEmoji.custom_emoji.name | Should -Be "laugh"
        $notionEmoji.custom_emoji.url  | Should -Be "https://example.com/laugh.png"
    }

    It "Should convert from object" {
        $obj = [PSCustomObject]@{
            custom_emoji = [PSCustomObject]@{
                id   = "101"
                name = "cool"
                url  = "https://example.com/cool.png"
            }
        }
        $notionEmoji = [notion_custom_emoji]::ConvertFromObject($obj)
        $notionEmoji.custom_emoji.id   | Should -Be "101"
        $notionEmoji.custom_emoji.name | Should -Be "cool"
        $notionEmoji.custom_emoji.url  | Should -Be "https://example.com/cool.png"
    }

    It "Should survive the way from JSON to the class and back" {
        # https://developers.notion.com/reference/emoji-and-icon#custom-emoji
        $json = '{"type":"custom_emoji","custom_emoji":{"id":"45ce454c-d427-4f53-9489-e5d0f3d1db6b","name":"bufo","url":"https://example.com/bufo.png"}}'

        $emoji = [notion_custom_emoji]::ConvertFromObject(($json | ConvertFrom-Json))

        $emoji.custom_emoji.name | Should -Be "bufo"
        $emoji.custom_emoji.url  | Should -Be "https://example.com/bufo.png"
        # Notion only takes the id
        $emoji.ToRequest() | ConvertTo-Json -Compress | Should -Be '{"type":"custom_emoji","custom_emoji":{"id":"45ce454c-d427-4f53-9489-e5d0f3d1db6b"}}'
    }

    It "Should convert an entry of the list of custom emojis" {
        # The list returns the emoji without the wrapper that an icon has.
        $entry = [PSCustomObject]@{ id = "101"; name = "cool"; url = "https://example.com/cool.png" }

        $emoji = [notion_custom_emoji]::ConvertFromObject($entry)

        $emoji.type              | Should -Be "custom_emoji"
        $emoji.custom_emoji.id   | Should -Be "101"
        $emoji.custom_emoji.name | Should -Be "cool"
    }

    It "Should be usable as an icon" {
        [notion_custom_emoji]::new("101", "cool", "") -is [notion_icon] | Should -BeTrue
    }

    It "Should return an existing custom emoji unchanged" {
        $emoji = [notion_custom_emoji]::new("101", "cool", "https://example.com/cool.png")

        [object]::ReferenceEquals([notion_custom_emoji]::ConvertFromObject($emoji), $emoji) | Should -BeTrue
    }

    It "Should stay empty when there is no emoji" {
        [notion_custom_emoji]::ConvertFromObject($null) | Should -BeNullOrEmpty
    }
}
