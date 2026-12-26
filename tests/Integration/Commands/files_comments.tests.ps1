BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'The file commands against Notion' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
    BeforeAll {
        $livePage = New-NotionTestPage
        $textFile = Join-Path -Path $TestDrive -ChildPath 'report.txt'
        Set-Content -Path $textFile -Value 'Größe: 5 €' -Encoding utf8NoBOM -NoNewline
        $imageFile = Join-Path -Path $TestDrive -ChildPath 'dot.png'
        # One transparent pixel.
        [System.IO.File]::WriteAllBytes($imageFile, [Convert]::FromBase64String(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='))
    }

    AfterAll { Remove-NotionTestPage }

    It 'Should upload a file and know its state' {
        $file = Send-NotionFile -Path $textFile -Confirm:$false

        $upload = Get-NotionFileUpload -FileUploadId $file.file_upload.id
        "$($upload.status)" | Should -Be 'uploaded'
        $upload.filename | Should -Be 'report.txt'
    }

    It 'Should attach an uploaded file whose content comes back unchanged' {
        $block = New-NotionFileBlock -File (Send-NotionFile -Path $textFile -Confirm:$false)
        $added = @(Add-NotionBlock -PageId $livePage.id -Block $block)

        $read = Get-NotionBlock -BlockId $added[0].id
        $read | Should -BeOfType 'notion_file_block'
        $content = (Invoke-WebRequest -Uri $read.file.file.url).RawContentStream.ToArray()
        [System.Text.Encoding]::UTF8.GetString($content) | Should -Be 'Größe: 5 €'
    }

    It 'Should attach an uploaded image' {
        $added = @(Add-NotionBlock -PageId $livePage.id -Block (New-NotionImageBlock -File (Send-NotionFile -Path $imageFile -Confirm:$false)))

        (Get-NotionBlock -BlockId $added[0].id) | Should -BeOfType 'notion_image_block'
    }

    It 'Should use an uploaded image as an icon' {
        $null = Update-NotionPage -PageId $livePage.id -Icon (Send-NotionFile -Path $imageFile -Confirm:$false) -Confirm:$false

        (Get-NotionPage -PageId $livePage.id).icon | Should -Not -BeNullOrEmpty
    }
}

Describe 'The comment commands against Notion' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
    BeforeAll {
        $livePage = New-NotionTestPage
        $comment = Add-NotionComment -PageId $livePage.id -RichText 'First comment' -Confirm:$false
    }

    AfterAll { Remove-NotionTestPage }

    It 'Should add a comment to a page and read it' {
        $read = @(Get-NotionComment -PageId $livePage.id)

        $read | Should -HaveCount 1
        -join $read[0].rich_text.plain_text | Should -Be 'First comment'
    }

    It 'Should reply in the same discussion' {
        $reply = Add-NotionComment -DiscussionId $comment.discussion_id -RichText 'Reply' -Confirm:$false

        $reply.discussion_id | Should -Be $comment.discussion_id
        @(Get-NotionComment -PageId $livePage.id) | Should -HaveCount 2
    }

    It 'Should comment on a block' {
        $block = @(Add-NotionBlock -PageId $livePage.id -Block (New-NotionParagraphBlock -RichText 'Text'))[0]
        $null = Add-NotionComment -BlockId $block.id -RichText 'On the block' -Confirm:$false

        -join @(Get-NotionComment -BlockId $block.id)[0].rich_text.plain_text | Should -Be 'On the block'
    }

    It 'Should change a comment' {
        $null = Update-NotionComment -CommentId $comment.id -RichText 'Changed' -Confirm:$false

        -join (Get-NotionComment -CommentId $comment.id).rich_text.plain_text | Should -Be 'Changed'
    }

    It 'Should remove a comment' {
        $null = Remove-NotionComment -CommentId $comment.id -Confirm:$false

        @(Get-NotionComment -PageId $livePage.id).id | Should -Not -Contain $comment.id
    }
}
