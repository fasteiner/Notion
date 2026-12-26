BeforeDiscovery {
    # The shared helper makes an own page below NOTION_TEST_PARENT and trashes it at the end.
    $helper = "$PSScriptRoot/../../Helpers/NotionTest.psm1"
    $script:live = $false
    if (Test-Path -Path $helper)
    {
        Import-Module $helper -Force
        Import-NotionTestModule
        $script:live = Test-NotionLive
    }
}

Describe 'Comments on a Notion page' -Tag 'Integration' -Skip:(-not $script:live) {
    BeforeAll {
        $livePage = New-NotionTestPage
        $text = 'pester comment {0:x8}' -f (Get-Random)
    }

    AfterAll { Remove-NotionTestPage }

    BeforeEach {
        # Notion allows three requests a second on average
        Start-Sleep -Milliseconds 400
    }

    It 'Should add a comment to the page' {
        $script:comment = Add-NotionComment -PageId $livePage.id -RichText $text -ErrorAction Stop

        $comment | Should -BeOfType 'notion_comment'
        $comment.parent | Should -BeOfType 'notion_page_parent'
        $comment.parent.page_id -replace '-' | Should -Be ($livePage.id -replace '-')
        $comment.discussion_id | Should -Not -BeNullOrEmpty
        $comment.rich_text[0].plain_text | Should -Be $text
    }

    It 'Should reply to the discussion of the comment' {
        $script:reply = Add-NotionComment -DiscussionId $comment.discussion_id -RichText @((New-NotionRichText -Text 'reply ' -Annotations (New-NotionRichTextAnnotation -Bold)), 'text') -ErrorAction Stop

        $reply.discussion_id | Should -Be $comment.discussion_id
        -join $reply.rich_text.plain_text | Should -Be 'reply text'
        $reply.rich_text[0].annotations.bold | Should -BeTrue
    }

    It 'Should list both comments of the page' {
        $comments = @(Get-NotionComment -PageId $livePage.id -ErrorAction Stop)

        $comments.id | Should -Contain $comment.id
        $comments.id | Should -Contain $reply.id
    }

    It 'Should retrieve one comment' {
        $one = Get-NotionComment -CommentId $comment.id -ErrorAction Stop

        $one.id | Should -Be $comment.id
        $one.rich_text[0].plain_text | Should -Be $text
    }

    It 'Should update its own comment' {
        $updated = Update-NotionComment -CommentId $comment.id -RichText "$text (edited)" -ErrorAction Stop

        $updated.rich_text[0].plain_text | Should -Be "$text (edited)"
    }

    It 'Should delete its own comment' {
        $deleted = $reply | Remove-NotionComment -Confirm:$false -ErrorAction Stop

        $deleted.id | Should -Be $reply.id
        Start-Sleep -Milliseconds 400
        @(Get-NotionComment -PageId $livePage.id -ErrorAction Stop).id | Should -Not -Contain $reply.id
    }

    It 'Should explain why a comment cannot be deleted' {
        # Notion answers 404 for a comment of someone else and for one that does not exist.
        $missing = [guid]::NewGuid().Guid

        $result = Remove-NotionComment -CommentId $missing -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable removeError

        $result | Should -BeNullOrEmpty
        $clear = @($removeError.Where({ $_.FullyQualifiedErrorId -like 'NotionCommentNotFoundOrNotOwned*' }))
        $clear.Count | Should -Be 1
        "$($clear[0])" | Should -BeLike "Comment $missing was not found, or it was not created by this integration*"
    }
}
