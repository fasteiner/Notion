Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop
}

Describe "Text block <Type>" -ForEach @(
    @{ Type = "bulleted_list_item" }
    @{ Type = "callout" }
    @{ Type = "numbered_list_item" }
    @{ Type = "paragraph" }
    @{ Type = "quote" }
    @{ Type = "to_do" }
    @{ Type = "toggle" }
) {
    BeforeAll {
        $json = @"
{
    "type": "$Type",
    "$Type": {
        "rich_text": [
            { "type": "text", "text": { "content": "one " }, "plain_text": "one " },
            { "type": "text", "text": { "content": "two" }, "plain_text": "two" }
        ],
        "color": "blue_background",
        "children": [ { "type": "divider", "divider": {} } ]
    }
}
"@
        $block = [notion_block]::ConvertFromObject(($json | ConvertFrom-Json -Depth 20))
    }

    It "Should share the common base class" {
        $block.$Type | Should -BeOfType "notion_text_block_structure"
    }

    It "Should survive the round trip from JSON to class to JSON" {
        $result = $block | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -Depth 20

        $result.type | Should -Be $Type
        $result.$Type.color | Should -Be "blue_background"
        $result.$Type.rich_text.Count | Should -Be 2
        $result.$Type.rich_text.text.content | Should -Be @("one ", "two")
        $result.$Type.children.Count | Should -Be 1
        $result.$Type.children[0].type | Should -Be "divider"
    }

    It "Should use the default color when the color is missing" {
        $value = "{`"type`":`"$Type`",`"$Type`":{`"rich_text`":[]}}" | ConvertFrom-Json

        [notion_block]::ConvertFromObject($value).$Type.color | Should -Be "default"
    }

    It "Should keep the color blue, whose enum value is 0" {
        $value = "{`"type`":`"$Type`",`"$Type`":{`"rich_text`":[],`"color`":`"blue`"}}" | ConvertFrom-Json

        [notion_block]::ConvertFromObject($value).$Type.color | Should -Be "blue"
    }

    It "Should accept rich text and children after new() without arguments" {
        $new = ("notion_$($Type)_block" -as [type])::new()

        $new.$Type.addRichText("more")
        $new.addChild([notion_divider_block]::new())

        $new.$Type.rich_text[0].plain_text | Should -Be "more"
        $new.$Type.children.Count | Should -Be 1
        $new.children.Count | Should -Be 0
    }

    It "Should be created from a text alone, with the default color" {
        $new = ("notion_$($Type)_block" -as [type])::new("one")

        $new.$Type.rich_text[0].plain_text | Should -Be "one"
        $new.$Type.color | Should -Be "default"
    }

    It "Should append rich text" {
        $value = "{`"type`":`"$Type`",`"$Type`":{`"rich_text`":[]}}" | ConvertFrom-Json
        $empty = [notion_block]::ConvertFromObject($value)

        $empty.$Type.addRichText("more")

        $empty.$Type.rich_text[0].plain_text | Should -Be "more"
    }
}

Describe "Details of single text blocks" {
    It "Should append rich text to a paragraph block" {
        $block = [notion_paragraph_block]::new("one")

        $block.addRichText("two")

        $block.paragraph.rich_text.plain_text | Should -Be @("one", "two")
    }

    It "Should keep the checked state of a to-do" {
        $value = '{"type":"to_do","to_do":{"rich_text":[],"checked":true}}' | ConvertFrom-Json

        [notion_block]::ConvertFromObject($value).to_do.checked | Should -BeTrue
    }

    It "Should keep a callout icon of type external" {
        $value = '{"type":"callout","callout":{"rich_text":[],"icon":{"type":"external","external":{"url":"https://example.com/i.png"}}}}' | ConvertFrom-Json

        [notion_block]::ConvertFromObject($value).callout.icon.external.url | Should -Be "https://example.com/i.png"
    }

    It "Should create an empty toggle without children" {
        $block = [notion_toggle_block]::new()

        $block.has_children | Should -BeFalse
        $block.children | Should -BeNullOrEmpty
    }

    It "Should create a numbered list item with a color" {
        [notion_numbered_list_item_block]::new("one", "red").numbered_list_item.color | Should -Be "red"
    }
}
