# Import the module containing the notion_comment class
Import-Module Pester

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

    <#
        If the QA tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    Write-Debug "ProjectName: $ProjectName"
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop -PassThru

}

Describe "notion_comment Tests" {
    Context "Constructor Tests" {
        It "Should create a default notion_comment" {
            $comment = [notion_comment]::new()

            $comment | Should -BeOfType "notion_comment"
            $comment.object | Should -Be "comment"
            $comment.id | Should -Not -BeNullOrEmpty
            { [datetime]::ParseExact($comment.created_time, "yyyy-MM-ddTHH:mm:ss.fffZ", $null) } | Should -Not -Throw
            $comment.rich_text.Count | Should -Be 0
        }

        It "Should create a notion_comment with a specific id" {
            $expectedId = "comment-id"

            $comment = [notion_comment]::new($expectedId)

            $comment.id | Should -Be $expectedId
            $comment.object | Should -Be "comment"
        }

        It "Should convert inputs to their expected types" {
            $parentObject = [PSCustomObject]@{
                type    = "page_id"
                page_id = "page-123"
            }
            $discussionId = "discussion-456"
            $createdTime = "2024-01-01T12:00:00Z"
            $lastEditedTime = "2024-01-02T13:00:00Z"
            $createdBy = [notion_user]::new("user-789")
            $richTextInput = "This is a comment"

            $comment = [notion_comment]::new($parentObject, $discussionId, $createdTime, $lastEditedTime, $createdBy, $richTextInput)

            $comment.parent | Should -BeOfType "notion_page_parent"
            $comment.parent.page_id | Should -Be $parentObject.page_id
            $comment.discussion_id | Should -Be $discussionId
            $comment.created_by | Should -Be $createdBy
            $comment.rich_text.Count | Should -Be 1
            $comment.rich_text[0] | Should -BeOfType "rich_text_text"
            $comment.rich_text[0].plain_text | Should -Be $richTextInput
            $comment.created_time | Should -Be $createdTime
            $comment.last_edited_time | Should -Be $lastEditedTime
        }

        It "Should create a notion_comment with explicit values" {
            $id = "comment-123"
            $parent = [notion_page_parent]::new("page-xyz")
            $discussionId = "discussion-abc"
            $createdTime = "2024-02-03T10:20:30.123Z"
            $lastEditedTime = "2024-02-04T11:21:31.456Z"
            $createdBy = [notion_user]::new("user-xyz")
            $richText = [rich_text_text]::new("Explicit comment")

            $comment = [notion_comment]::new($id, $parent, $discussionId, $createdTime, $lastEditedTime, $createdBy, $richText)

            $comment.id | Should -Be $id
            $comment.parent | Should -Be $parent
            $comment.discussion_id | Should -Be $discussionId
            $comment.created_time | Should -Be $createdTime
            $comment.last_edited_time | Should -Be $lastEditedTime
            $comment.created_by | Should -Be $createdBy
            $comment.rich_text.Count | Should -Be 1
            $comment.rich_text[0].plain_text | Should -Be "Explicit comment"
        }
    }

    Context "ConvertFromObject Tests" {
        It "Should convert from a PSCustomObject to notion_comment" {
            $parent = [notion_page_parent]::new("page-555")
            $createdBy = [notion_user]::new("user-321")
            $richTextObjects = @(
                [PSCustomObject]@{
                    type = "text"
                    text = [PSCustomObject]@{
                        content = "Converted comment"
                        link    = $null
                    }
                    plain_text  = "Converted comment"
                    annotations = $null
                    href        = $null
                }
            )
            $createdTimeString = "2024-03-05T09:08:07Z"
            $lastEditedTimeString = "2024-03-05T10:11:12Z"

            $inputObject = [PSCustomObject]@{
                id               = "comment-555"
                parent           = $parent
                discussion_id    = "discussion-555"
                created_time     = $createdTimeString
                last_edited_time = $lastEditedTimeString
                created_by       = $createdBy
                rich_text        = $richTextObjects
            }

            $comment = [notion_comment]::ConvertfromObject($inputObject)

            $expectedCreatedTime = InModuleScope $global:moduleName -Parameters @{ InputDate = $createdTimeString } {
                param ($InputDate)
                ConvertTo-NotionFormattedDateTime -InputDate $InputDate -fieldName "created_time"
            }

            $expectedLastEditedTime = InModuleScope $global:moduleName -Parameters @{ InputDate = $lastEditedTimeString } {
                param ($InputDate)
                ConvertTo-NotionFormattedDateTime -InputDate $InputDate -fieldName "last_edited_time"
            }

            $comment | Should -BeOfType "notion_comment"
            $comment.id | Should -Be $inputObject.id
            $comment.parent | Should -Be $parent
            $comment.discussion_id | Should -Be $inputObject.discussion_id
            $comment.created_by | Should -Be $createdBy
            $comment.created_time | Should -Be $expectedCreatedTime
            $comment.last_edited_time | Should -Be $expectedLastEditedTime
            $comment.rich_text.Count | Should -Be $richTextObjects.Count
            $comment.rich_text[0] | Should -BeOfType "rich_text_text"
            $comment.rich_text[0].plain_text | Should -Be $richTextObjects[0].plain_text
        }

        It "Should convert an API response with a block parent, a display name and attachments" {
            $json = @'
{
    "object": "comment",
    "id": "c0000000-0000-4000-8000-000000000001",
    "parent": { "type": "block_id", "block_id": "b0000000-0000-4000-8000-000000000001" },
    "discussion_id": "d0000000-0000-4000-8000-000000000001",
    "created_time": "2025-01-02T03:04:00.000Z",
    "last_edited_time": "2025-01-02T03:05:00.000Z",
    "created_by": { "object": "user", "id": "u0000000-0000-4000-8000-000000000001" },
    "rich_text": [
        { "type": "text", "text": { "content": "Hello ", "link": null }, "annotations": { "bold": false, "italic": false, "strikethrough": false, "underline": false, "code": false, "color": "default" }, "plain_text": "Hello ", "href": null },
        { "type": "text", "text": { "content": "World", "link": null }, "annotations": { "bold": true, "italic": false, "strikethrough": false, "underline": false, "code": false, "color": "default" }, "plain_text": "World", "href": null }
    ],
    "display_name": { "type": "integration", "resolved_name": "Test integration" },
    "attachments": [ { "category": "image", "file": { "url": "https://example.com/a.png", "expiry_time": "2025-01-02T04:04:00.000Z" } } ]
}
'@
            $comment = [notion_comment]::ConvertFromObject(($json | ConvertFrom-Json))

            $comment.parent | Should -BeOfType "notion_block_parent"
            $comment.parent.block_id | Should -Be "b0000000-0000-4000-8000-000000000001"
            $comment.created_by | Should -BeOfType "notion_user"
            $comment.created_by.id | Should -Be "u0000000-0000-4000-8000-000000000001"
            $comment.rich_text.Count | Should -Be 2
            $comment.rich_text[1].annotations.bold | Should -BeTrue
            -join $comment.rich_text.plain_text | Should -Be "Hello World"
            $comment.display_name.type | Should -Be "integration"
            $comment.display_name.resolved_name | Should -Be "Test integration"
            $comment.attachments.Count | Should -Be 1
            $comment.attachments[0].category | Should -Be "image"
        }

        It "Should convert a response without rich text, display name or attachments" {
            $comment = [notion_comment]::ConvertFromObject([PSCustomObject]@{
                    object           = "comment"
                    id               = "c2"
                    parent           = [PSCustomObject]@{ type = "page_id"; page_id = "p2" }
                    discussion_id    = "d2"
                    created_time     = "2025-01-02T03:04:00.000Z"
                    last_edited_time = "2025-01-02T03:04:00.000Z"
                    created_by       = [PSCustomObject]@{ object = "user"; id = "u2" }
                    rich_text        = @()
                })

            $comment.id | Should -Be "c2"
            $comment.parent | Should -BeOfType "notion_page_parent"
            $comment.rich_text.Count | Should -Be 0
            $comment.display_name | Should -BeNullOrEmpty
            $comment.attachments.Count | Should -Be 0
        }

        It "Should return null for null input" {
            [notion_comment]::ConvertFromObject($null) | Should -BeNullOrEmpty
        }
    }

    Context "Constructor input handling" {
        It "Should create a reply to a discussion without a parent" {
            $comment = [notion_comment]::new($null, "discussion-1", $null, $null, $null, "Reply")

            $comment.parent | Should -BeNullOrEmpty
            $comment.discussion_id | Should -Be "discussion-1"
            $comment.rich_text[0].plain_text | Should -Be "Reply"
        }

        It "Should accept a parent as hashtable without type" {
            $page = [notion_comment]::new(@{ page_id = "page-1" }, $null, $null, $null, $null, "x")
            $block = [notion_comment]::new(@{ block_id = "block-1" }, $null, $null, $null, $null, "x")

            $page.parent | Should -BeOfType "notion_page_parent"
            $page.parent.page_id | Should -Be "page-1"
            $block.parent | Should -BeOfType "notion_block_parent"
            $block.parent.block_id | Should -Be "block-1"
        }

        It "Should keep given created and last edited times" {
            $comment = [notion_comment]::new($null, "d", "2024-01-01T12:00:00.000Z", "2024-01-02T12:00:00.000Z", $null, "x")

            $comment.created_time | Should -Be "2024-01-01T12:00:00.000Z"
            $comment.last_edited_time | Should -Be "2024-01-02T12:00:00.000Z"
        }

        It "Should accept an array of strings and rich text objects" {
            $richText = @("Plain ", [rich_text_text]::new("object"))

            $comment = [notion_comment]::new([notion_page_parent]::new("p"), $null, $null, $null, $null, $richText)

            $comment.rich_text.Count | Should -Be 2
            $comment.rich_text | Should -BeOfType "rich_text"
            -join $comment.rich_text.plain_text | Should -Be "Plain object"
        }

        It "Should accept a single rich text object in the full constructor" {
            $comment = [notion_comment]::new("id", [notion_page_parent]::new("p"), $null, $null, $null, $null, @([rich_text_text]::new("a"), [rich_text_text]::new("b")))

            $comment.rich_text.Count | Should -Be 2
        }
    }
}
