BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "notion_emoji class" {

    Context "Constructor" {
        It "Creates an instance with no emoji" {
            $obj = [notion_emoji]::new()
            $obj | Should -BeOfType notion_emoji
            $obj.emoji | Should -BeNullOrEmpty
            $obj.type | Should -Be "emoji"
        }

        It "Creates an instance with an emoji" {
            $obj = [notion_emoji]::new("😀")
            $obj.emoji | Should -Be "😀"
            $obj.type | Should -Be "emoji"
        }
    }

    Context "ConvertFromObject static method" {
        It "Returns the same object if already notion_emoji" {
            $obj = [notion_emoji]::new("😎")
            $result = [notion_emoji]::ConvertFromObject($obj)
            $result | Should -Be $obj
        }

        It "Creates from string" {
            $result = [notion_emoji]::ConvertFromObject("🔥")
            $result | Should -BeOfType notion_emoji
            $result.emoji | Should -Be "🔥"
        }

        It "Creates from object with emoji property" {
            $input = [PSCustomObject]@{ emoji = "💡" }
            $result = [notion_emoji]::ConvertFromObject($input)
            $result | Should -BeOfType notion_emoji
            $result.emoji | Should -Be "💡"
        }
    }

    Context "ToRequest method" {
        It "Survives the way from JSON to the class and back" {
            # https://developers.notion.com/reference/emoji-and-icon#emoji
            $json = '{"type":"emoji","emoji":"😻"}'

            $result = [notion_icon]::ConvertFromObject(($json | ConvertFrom-Json))

            $result.ToRequest() | ConvertTo-Json -Compress | Should -Be $json
        }
    }
}
