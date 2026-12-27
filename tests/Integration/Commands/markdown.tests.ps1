BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Plain Markdown against Notion' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
    BeforeAll { $livePage = New-NotionTestPage }
    AfterAll { Remove-NotionTestPage }

    It 'Should come back as it went in' {
        $plain = @(
            '# Title', '', 'With **bold**, *italic*, ~~old~~, `code` and [a link](https://example.com/a?b=1&c=2).', ''
            'Line one\', 'line two, äöü €.', '', '- a', '  - b', '- c', '', '1. one', '2. two', '', '- [ ] open', '- [x] done', ''
            '> A quote', '', '```powershell', 'Get-Process | Where-Object { $_.CPU }', '```', '', '```', 'no language', '```', ''
            '| a | b |', '| --- | --- |', '| **1** | c \| d |', '', '---', '', '100 \$ and 200 \$, but $x^2$.', '', '$$', 'a+b', '$$', ''
        ) -join "`n"
        $source = Join-Path -Path $TestDrive -ChildPath 'in.md'
        $target = Join-Path -Path $TestDrive -ChildPath 'out.md'
        [System.IO.File]::WriteAllText($source, $plain)

        $null = Set-NotionPageMarkdown -PageId $livePage.id -Path $source -Plain -Confirm:$false
        Get-NotionPageMarkdown -PageId $livePage.id -OutFile $target -Plain

        [System.IO.File]::ReadAllText($target) | Should -BeExactly $plain
    }

    It 'Should write what Notion reads differently or refuses' {
        $null = Set-NotionPageMarkdown -PageId $livePage.id -Plain -Confirm:$false -Markdown (
            "100 `$ and 200 `$`n`n``````what`na`n```````n`nText ![image](https://www.notion.so/images/page-cover/webb4.jpg) text")

        $blocks = @(Get-NotionPageChildren -PageId $livePage.id)
        $blocks.type | Should -Be 'paragraph', 'code', 'paragraph'
        $blocks[0].paragraph.rich_text.plain_text | Should -Be '100 $ and 200 $'
        "$($blocks[1].code.language)" | Should -Be 'plain text'
    }

    It 'Should read the blocks of Notion as plain Markdown' {
        $page = New-NotionPage -Parent $livePage -Title 'Blocks' -Children @(
            New-NotionCalloutBlock -RichText 'Note' -Icon '💡' -Children (New-NotionParagraphBlock -RichText 'inside')
            New-NotionToggleBlock -RichText 'More' -Children (New-NotionToDoBlock -RichText 'Task')
            New-NotionParagraphBlock -RichText 'red' -Color red
        )

        $plain = (Get-NotionPageMarkdown -PageId $page.id -Plain -WarningVariable warnings -WarningAction SilentlyContinue).markdown

        $plain | Should -BeExactly "> 💡 Note`n>`n> inside`n`n- More`n  - [ ] Task`n`nred"
        "$warnings" | Should -BeLike '*colors*'
    }
}
