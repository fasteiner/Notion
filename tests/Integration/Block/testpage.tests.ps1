BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

BeforeDiscovery {
    $file = 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf'
    $image = 'https://www.notion.so/images/page-cover/webb4.jpg'
    $video = 'https://www.youtube.com/watch?v=dQw4w9WgXcQ'
    # Every block the API can create, made by the module's own command.
    $blockCases = @(
        @{ Type = 'paragraph'; New = { New-NotionParagraphBlock -RichText 'Text' } }
        @{ Type = 'heading_1'; New = { New-NotionHeadingBlock -Text 'Text' -Level 1 } }
        @{ Type = 'heading_2'; New = { New-NotionHeadingBlock -Text 'Text' -Level 2 } }
        @{ Type = 'heading_3'; New = { New-NotionHeadingBlock -Text 'Text' -Level 3 } }
        @{ Type = 'bulleted_list_item'; New = { New-NotionBulletedListItemBlock -RichText 'Text' } }
        @{ Type = 'numbered_list_item'; New = { New-NotionNumberedListItemBlock -RichText 'Text' } }
        @{ Type = 'to_do'; New = { New-NotionToDoBlock -rich_text 'Text' -Checked } }
        @{ Type = 'toggle'; New = { New-NotionToggleBlock -RichText 'Text' } }
        @{ Type = 'quote'; New = { New-NotionQuoteBlock -RichText 'Text' } }
        @{ Type = 'callout'; New = { New-NotionCalloutBlock -RichText 'Text' } }
        @{ Type = 'code'; New = { New-NotionCodeBlock -Text 'Get-Date' -Language 'powershell' } }
        @{ Type = 'equation'; New = { New-NotionEquationBlock -Expression 'e=mc^2' } }
        @{ Type = 'divider'; New = { New-NotionDividerBlock } }
        @{ Type = 'breadcrumb'; New = { New-NotionBreadcrumbBlock } }
        @{ Type = 'table_of_contents'; New = { New-NotionTableOfContentsBlock } }
        @{ Type = 'bookmark'; New = { New-NotionBookmarkBlock -Url 'https://www.notion.com' } }
        @{ Type = 'embed'; New = { New-NotionEmbedBlock -Url 'https://www.notion.com' } }
        @{ Type = 'image'; New = { New-NotionImageBlock -File (New-NotionFile -Type 'external' -Url $Url) }; Url = $image }
        @{ Type = 'video'; New = { New-NotionVideoBlock -caption 'Text' -url $Url }; Url = $video }
        @{ Type = 'pdf'; New = { New-NotionPdfBlock -caption 'Text' -url $Url }; Url = $file }
        @{ Type = 'file'; New = { New-NotionFileBlock -Name 'dummy.pdf' -Caption 'Text' -Url $Url }; Url = $file }
    )
}

Describe 'Every block type, written and read back' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
    BeforeAll { $livePage = New-NotionTestPage }
    AfterAll { Remove-NotionTestPage }

    It 'Should write and read a <Type> block' -ForEach $blockCases {
        $block = & $New

        $added = @(Add-NotionBlockToPage -PageID $livePage.id -Block $block -ErrorAction Stop)
        $read = Get-NotionBlock -BlockId $added[0].id -ErrorAction Stop

        "$($read.type)" | Should -Be $Type
        $read | Should -BeOfType "notion_$($Type)_block"
        if ($block.$Type.rich_text)
        {
            -join $read.$Type.rich_text.plain_text | Should -Be (-join $block.$Type.rich_text.plain_text)
        }
    }
}

# What the API cannot create (unsupported, link_preview): an existing page, only read.
Describe 'An existing page with every block type' -Tag 'Integration' -Skip:(-not ($env:NOTION_BEARER_TOKEN -and $env:TEST_PAGE_BLOCK)) {
    BeforeAll { Connect-NotionLive }
    AfterAll { Remove-NotionTestPage }

    It 'Should convert every block' {
        $children = @(Invoke-NotionApiCall -uri "/blocks/$env:TEST_PAGE_BLOCK/children" -method GET -ErrorAction Stop)
        $children | Should -Not -BeNullOrEmpty
        foreach ($child in $children.Where({ $_.type -ne 'unsupported' }))
        {
            $child | ConvertTo-NotionObject | Should -BeOfType "notion_$($child.type -replace '_block$')_block"
        }
    }
}
