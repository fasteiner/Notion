BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'The page commands against Notion' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
    BeforeAll {
        $livePage = New-NotionTestPage
        $parent = New-NotionParent -Type 'page_id' -Id $livePage.id
        $page = New-NotionPage -Parent $parent -Title 'Page' -Icon '📄' -Children (New-NotionParagraphBlock -RichText 'First')
    }

    AfterAll { Remove-NotionTestPage }

    It 'Should connect with a token' {
        $connection = Connect-Notion -BearerToken (ConvertTo-SecureString $env:NOTION_BEARER_TOKEN -AsPlainText -Force)

        $connection.url | Should -Be 'https://api.notion.com/v1'
    }

    It 'Should change title, icon and cover and keep the umlauts' {
        $cover = New-NotionFile -Type 'external' -Url 'https://www.notion.so/images/page-cover/webb4.jpg'
        $null = Update-NotionPage -PageId $page.id -Title 'Größe: 5 €' -Icon '🔔' -Cover $cover -Confirm:$false

        $read = Get-NotionPage -PageId $page.id
        -join $read.properties['title'].title.plain_text | Should -Be 'Größe: 5 €'
        $read.icon.emoji | Should -Be '🔔'
        $read.cover | Should -Not -BeNullOrEmpty
    }

    It 'Should take icon and cover away with $null' {
        $null = Update-NotionPage -PageId $page.id -Icon $null -Cover $null -Confirm:$false

        $read = Get-NotionPage -PageId $page.id
        $read.icon | Should -BeNullOrEmpty
        $read.cover | Should -BeNullOrEmpty
    }

    It 'Should change nothing with -WhatIf' {
        $null = Remove-NotionPage -PageId $page.id -WhatIf

        (Get-NotionPage -PageId $page.id).in_trash | Should -BeFalse
    }

    It 'Should move a page to the trash and back' {
        $null = Remove-NotionPage -PageId $page.id -Confirm:$false
        (Get-NotionPage -PageId $page.id).in_trash | Should -BeTrue

        $null = Restore-NotionPage -PageId $page.id -Confirm:$false
        (Get-NotionPage -PageId $page.id).in_trash | Should -BeFalse
    }

    It 'Should move a page below another one' {
        $target = New-NotionPage -Parent $parent -Title 'Target'
        $moving = New-NotionPage -Parent $parent -Title 'Moving'

        $null = Move-NotionPage -PageId $moving.id -ParentPageId $target.id -Confirm:$false

        (Get-NotionPage -PageId $moving.id).parent.page_id | Should -Be $target.id
    }

    It 'Should write, add to, change and read Markdown' {
        $markdown = New-NotionPage -Parent $parent -Title 'Markdown'
        $null = Set-NotionPageMarkdown -PageId $markdown.id -Markdown "## List`n- one" -Confirm:$false
        $null = Add-NotionPageMarkdown -PageId $markdown.id -Markdown '- two' -Confirm:$false
        $null = Update-NotionPageMarkdown -PageId $markdown.id -OldText 'one' -NewText 'first' -Confirm:$false

        $text = (Get-NotionPageMarkdown -PageId $markdown.id).markdown
        $text | Should -Match '## List'
        $text | Should -Match '- first'
        $text | Should -Match '- two'
    }

    It 'Should say that a page is not there' {
        { Get-NotionPage -PageId '00000000-0000-4000-8000-000000000000' -ErrorAction Stop } | Should -Throw
    }
}

Describe 'The block commands against Notion' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
    BeforeAll { $livePage = New-NotionTestPage }
    AfterAll { Remove-NotionTestPage }

    It 'Should write more than 100 blocks in their order and read them all' {
        $blocks = foreach ($number in 1..105) { New-NotionParagraphBlock -RichText "Line $number" }
        $page = New-NotionPage -Parent (New-NotionParent -Type 'page_id' -Id $livePage.id) -Title 'Many' -Children $blocks

        $read = @(Get-NotionPageChildren -PageId $page.id)

        $read | Should -HaveCount 105
        $read[0].paragraph.rich_text[0].plain_text | Should -Be 'Line 1'
        $read[104].paragraph.rich_text[0].plain_text | Should -Be 'Line 105'
    }

    It 'Should write columns with their content' {
        $left = New-NotionParagraphBlock -RichText 'left' | New-NotionColumnBlock
        $right = New-NotionParagraphBlock -RichText 'right' | New-NotionColumnBlock
        $added = @(Add-NotionBlock -PageId $livePage.id -Block (New-NotionColumnListBlock -Children $left, $right))

        $columns = @(Get-NotionBlockChildren -BlockId $added[0].id)
        $columns | Should -HaveCount 2
        @(Get-NotionBlockChildren -BlockId $columns[1].id)[0].paragraph.rich_text[0].plain_text | Should -Be 'right'
    }

    It 'Should keep links and mentions of a date and a page' {
        $text = @(
            New-NotionRichTextText -Text 'Notion ' -Link 'https://www.notion.com/'
            New-NotionRichTextMention -Date '2026-12-31'
            New-NotionRichTextMention -PageId $livePage.id
        )
        $added = @(Add-NotionBlock -PageId $livePage.id -Block (New-NotionParagraphBlock -RichText $text))

        $read = (Get-NotionBlock -BlockId $added[0].id).paragraph.rich_text
        $read[0].href | Should -Be 'https://www.notion.com/'
        "$($read[1].plain_text)" | Should -Match '2026-12-31|December 31'
        $read[2].mention.page.id | Should -Be $livePage.id
    }

    It 'Should change and remove a block' {
        $added = @(Add-NotionBlock -PageId $livePage.id -Block (New-NotionToDoBlock -RichText 'Task'))
        $null = Update-NotionBlock -BlockId $added[0].id -Properties @{ to_do = @{ checked = $true } } -Confirm:$false
        (Get-NotionBlock -BlockId $added[0].id).to_do.checked | Should -BeTrue

        $null = Remove-NotionBlock -BlockId $added[0].id -Confirm:$false
        @(Get-NotionPageChildren -PageId $livePage.id).id | Should -Not -Contain $added[0].id
    }
}
