BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Callout blocks on a Notion page' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
    BeforeAll {
        $livePage = New-NotionTestPage
        $richText = @(
            (New-NotionRichText -Text 'It is not so hard to create content by the '),
            (New-NotionRichText -Text 'Notion ' -Annotations (New-NotionRichTextAnnotation -Bold)),
            (New-NotionRichText -Text 'Module')
        )
        $page = New-NotionPage -parent_obj (New-NotionParent -Type 'page_id' -Id $livePage.id) -Title 'Callouts' -children @(
            (New-NotionCalloutBlock -RichText 'This is a callout' -Icon '🔥' -Color 'yellow'),
            (New-NotionCalloutBlock -RichText $richText -Icon (New-NotionEmoji -Emoji '🔔') -Color 'red_background')
        )
        $blocks = @(Get-NotionPageChildren -PageId $page.id)
    }

    AfterAll { Remove-NotionTestPage }

    It 'Should read both callouts back' {
        $blocks | Should -HaveCount 2
        $blocks | Should -BeOfType 'notion_callout_block'
    }

    It 'Should keep text, icon and color' {
        $blocks[0].callout.rich_text[0].plain_text | Should -Be 'This is a callout'
        $blocks[0].callout.icon.emoji | Should -Be '🔥'
        "$($blocks[0].callout.color)" | Should -Be 'yellow'
        "$($blocks[1].callout.color)" | Should -Be 'red_background'
    }

    It 'Should keep the annotations of a rich text' {
        -join $blocks[1].callout.rich_text.plain_text | Should -Be 'It is not so hard to create content by the Notion Module'
        $blocks[1].callout.rich_text[1].annotations.bold | Should -BeTrue
    }
}
