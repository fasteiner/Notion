# FILE: New-NotionComment.Tests.ps1
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

    <#
        If the tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Import-Module -Name "$script:projectPath/output/module/$ProjectName" -Force -ErrorAction Stop -PassThru
}

BeforeAll {
    . "$PSScriptRoot/Comment.Fixtures.ps1"
}

Describe "New-NotionComment" {
    BeforeEach {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { throw "New-NotionComment must not call the API" }
    }

    It "Should create a local comment on a page without calling the API" {
        $comment = New-NotionComment -Parent ([notion_page_parent]::new("page-1")) -RichText "Local"

        $comment | Should -BeOfType "notion_comment"
        $comment.parent.page_id | Should -Be "page-1"
        $comment.rich_text[0].plain_text | Should -Be "Local"
        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0
    }

    It "Should create a reply to a discussion" {
        $comment = New-NotionComment -DiscussionId "discussion-1" -RichText "Reply"

        $comment.discussion_id | Should -Be "discussion-1"
        $comment.parent | Should -BeNullOrEmpty
    }

    It "Should accept a parent hashtable and several rich text parts" {
        $comment = New-NotionComment -Parent @{ block_id = "block-1" } -RichText "a", "b"

        $comment.parent | Should -BeOfType "notion_block_parent"
        $comment.rich_text.Count | Should -Be 2
    }

    It "Should keep the parameter names of the first draft as aliases" {
        $comment = New-NotionComment -parent @{ page_id = "page-1" } -discussion_id "d" -rich_text "x" -created_time "2024-01-01T12:00:00.000Z"

        $comment.discussion_id | Should -Be "d"
        $comment.created_time | Should -Be "2024-01-01T12:00:00.000Z"
    }
}
