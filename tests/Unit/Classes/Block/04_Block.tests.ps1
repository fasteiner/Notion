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

Describe "notion_block" {
    BeforeAll {
        function New-ApiBlock
        {
            param ([string] $Type, [string] $Payload = '{}')

            return @"
{
    "object": "block",
    "id": "11111111-1111-4111-8111-111111111111",
    "parent": { "type": "page_id", "page_id": "22222222-2222-4222-8222-222222222222" },
    "created_time": "2026-01-02T03:04:00.000Z",
    "last_edited_time": "2026-01-03T03:04:00.000Z",
    "created_by": { "object": "user", "id": "33333333-3333-4333-8333-333333333333" },
    "last_edited_by": { "object": "user", "id": "33333333-3333-4333-8333-333333333333" },
    "has_children": false,
    "archived": false,
    "in_trash": false,
    "type": "$Type",
    "$Type": $Payload
}
"@ | ConvertFrom-Json -Depth 20
        }
    }

    Context "Dispatch by type name" {
        It "Should convert <Type> to <Class>" -ForEach @(
            @{ Type = "bookmark"; Class = "notion_bookmark_block"; Payload = '{"caption":[],"url":"https://example.com"}' }
            @{ Type = "breadcrumb"; Class = "notion_breadcrumb_block"; Payload = '{}' }
            @{ Type = "bulleted_list_item"; Class = "notion_bulleted_list_item_block"; Payload = '{"rich_text":[],"color":"default"}' }
            @{ Type = "callout"; Class = "notion_callout_block"; Payload = '{"rich_text":[],"color":"default"}' }
            @{ Type = "child_database"; Class = "notion_child_database_block"; Payload = '{"title":"db"}' }
            @{ Type = "child_page"; Class = "notion_child_page_block"; Payload = '{"title":"page"}' }
            @{ Type = "code"; Class = "notion_code_block"; Payload = '{"caption":[],"rich_text":[],"language":"json"}' }
            @{ Type = "column"; Class = "notion_column_block"; Payload = '{}' }
            @{ Type = "column_list"; Class = "notion_column_list_block"; Payload = '{}' }
            @{ Type = "divider"; Class = "notion_divider_block"; Payload = '{}' }
            @{ Type = "embed"; Class = "notion_embed_block"; Payload = '{"caption":[],"url":"https://example.com"}' }
            @{ Type = "equation"; Class = "notion_equation_block"; Payload = '{"expression":"e=mc^2"}' }
            @{ Type = "file"; Class = "notion_file_block"; Payload = '{"type":"external","name":"a.txt","external":{"url":"https://example.com/a.txt"}}' }
            @{ Type = "heading_1"; Class = "notion_heading_1_block"; Payload = '{"rich_text":[],"color":"default","is_toggleable":false}' }
            @{ Type = "heading_2"; Class = "notion_heading_2_block"; Payload = '{"rich_text":[],"color":"default","is_toggleable":false}' }
            @{ Type = "heading_3"; Class = "notion_heading_3_block"; Payload = '{"rich_text":[],"color":"default","is_toggleable":false}' }
            @{ Type = "image"; Class = "notion_image_block"; Payload = '{"type":"external","external":{"url":"https://example.com/a.png"}}' }
            @{ Type = "link_preview"; Class = "notion_link_preview_block"; Payload = '{"url":"https://example.com"}' }
            @{ Type = "numbered_list_item"; Class = "notion_numbered_list_item_block"; Payload = '{"rich_text":[],"color":"default"}' }
            @{ Type = "paragraph"; Class = "notion_paragraph_block"; Payload = '{"rich_text":[],"color":"default"}' }
            @{ Type = "pdf"; Class = "notion_PDF_block"; Payload = '{"type":"external","external":{"url":"https://example.com/a.pdf"}}' }
            @{ Type = "quote"; Class = "notion_quote_block"; Payload = '{"rich_text":[],"color":"default"}' }
            @{ Type = "synced_block"; Class = "notion_synced_block"; Payload = '{"synced_from":null}' }
            @{ Type = "table"; Class = "notion_table_block"; Payload = '{"table_width":2,"has_column_header":false,"has_row_header":false}' }
            @{ Type = "table_of_contents"; Class = "notion_table_of_contents_block"; Payload = '{"color":"default"}' }
            @{ Type = "table_row"; Class = "notion_table_row_block"; Payload = '{"cells":[]}' }
            @{ Type = "to_do"; Class = "notion_to_do_block"; Payload = '{"rich_text":[],"checked":false,"color":"default"}' }
            @{ Type = "toggle"; Class = "notion_toggle_block"; Payload = '{"rich_text":[],"color":"default"}' }
            @{ Type = "video"; Class = "notion_video_block"; Payload = '{"type":"external","external":{"url":"https://example.com/a.mp4"}}' }
        ) {
            $block = [notion_block]::ConvertFromObject((New-ApiBlock -Type $Type -Payload $Payload))

            $block.GetType().Name | Should -Be $Class
            $block.type | Should -Be $Type
            $block.id | Should -Be "11111111-1111-4111-8111-111111111111"
            $block.parent.page_id | Should -Be "22222222-2222-4222-8222-222222222222"
            $block.created_time | Should -Be "2026-01-02T03:04:00.000Z"
            $block.created_by.id | Should -Be "33333333-3333-4333-8333-333333333333"
        }

        It "Should return an existing block unchanged" {
            $block = [notion_divider_block]::new()

            [object]::ReferenceEquals([notion_block]::ConvertFromObject($block), $block) | Should -BeTrue
        }

        It "Should convert a block without metadata without writing an error" {
            $block = [notion_block]::ConvertFromObject(@{ type = "divider"; divider = @{} }) 2>&1

            @($block).Count | Should -Be 1
            $block | Should -BeOfType "notion_divider_block"
            $block.parent | Should -BeNullOrEmpty
        }
    }

    Context "Lookup of the classes" {
        It "Should work after a fresh import and after importing the module again" {
            $manifest = (Get-Module -Name $moduleName).Path -replace 'psm1$', 'psd1'
            $script = @"
`$value = @{ object = 'block'; type = 'to_do'; to_do = @{ rich_text = @(); checked = `$true } }
Import-Module -Name '$manifest'
(ConvertTo-NotionObject -InputObject `$value).GetType().Name
Import-Module -Name '$manifest' -Force
(ConvertTo-NotionObject -InputObject `$value).GetType().Name
"@
            $result = @(pwsh -NoProfile -NonInteractive -Command $script) -like "notion_*"

            $result | Should -Be @("notion_to_do_block", "notion_to_do_block")
        }
    }

    Context "Unsupported blocks" {
        It "Should keep id, metadata and raw data of the type <Type>" -ForEach @(
            @{ Type = "unsupported" }
            @{ Type = "template" }
            @{ Type = "heading" }
            @{ Type = "brand_new_type" }
            @{ Type = "Not-A-Class]Name" }
        ) {
            $value = New-ApiBlock -Type $Type -Payload '{"answer":42}'

            $block = [notion_block]::ConvertFromObject($value) 2>&1

            @($block).Count | Should -Be 1
            $block | Should -BeOfType "notion_unsupported_block"
            $block | Should -BeOfType "notion_block"
            $block.type | Should -Be "unsupported"
            $block.original_type | Should -Be $Type
            $block.id | Should -Be "11111111-1111-4111-8111-111111111111"
            $block.parent.page_id | Should -Be "22222222-2222-4222-8222-222222222222"
            $block.last_edited_time | Should -Be "2026-01-03T03:04:00.000Z"
            [object]::ReferenceEquals($block.raw, $value) | Should -BeTrue
        }

        It "Should fall back when a known type has content the class cannot read" {
            $value = New-ApiBlock -Type "paragraph" -Payload '{"rich_text":[],"color":"ultraviolet"}'

            $block = [notion_block]::ConvertFromObject($value) 2>&1

            @($block).Count | Should -Be 1
            $block | Should -BeOfType "notion_unsupported_block"
            $block.original_type | Should -Be "paragraph"
            $block.raw.paragraph.color | Should -Be "ultraviolet"
        }

        It "Should not stop the conversion of the blocks around it" {
            $blocks = @("divider", "brand_new_type", "breadcrumb").ForEach({ [notion_block]::ConvertFromObject((New-ApiBlock -Type $_)) })

            $blocks.ForEach({ $_.GetType().Name }) | Should -Be @("notion_divider_block", "notion_unsupported_block", "notion_breadcrumb_block")
        }
    }

    Context "Invalid input" {
        It "Should return null for null" {
            [notion_block]::ConvertFromObject($null) | Should -BeNullOrEmpty
        }

        It "Should throw when the type is missing" {
            { [notion_block]::ConvertFromObject(@{ paragraph = @{} }) } | Should -Throw "*type*"
        }

        It "Should keep a partial block from Notion, which has only object and id" {
            $block = [notion_block]::ConvertFromObject(@{ object = "block"; id = "1" })

            $block | Should -BeOfType "notion_unsupported_block"
            $block.id | Should -Be "1"
            $block.original_type | Should -BeNullOrEmpty
        }

        It "Should throw for an object that is not a block" {
            $list = '{"object":"list","results":[],"type":"block","block":{}}' | ConvertFrom-Json

            { [notion_block]::ConvertFromObject($list) } | Should -Throw "*list*"
        }

        It "Should throw for wrong input of the caller, which has no id" {
            { [notion_block]::ConvertFromObject(@{ type = "paragraph"; paragraph = @{ rich_text = @(); color = "Ultraviolet" } }) } | Should -Throw "*Ultraviolet*"
            { [notion_block]::ConvertFromObject(@{ type = "paragraf"; paragraf = @{} }) } | Should -Throw "*paragraf*"
            { [notion_paragraph_block]::new("x").addChild(@{ type = "paragraf" }) } | Should -Throw "*paragraf*"
        }
    }

    Context "New blocks" {
        It "Should not invent a time" {
            $block = [notion_paragraph_block]::new("x")

            $block.created_time | Should -BeNullOrEmpty
            $block.last_edited_time | Should -BeNullOrEmpty
        }
    }

    Context "Children" {
        It "Should store children where the API expects them for <Type>" -ForEach @(
            @{ Type = "bulleted_list_item" }
            @{ Type = "callout" }
            @{ Type = "numbered_list_item" }
            @{ Type = "paragraph" }
            @{ Type = "quote" }
            @{ Type = "to_do" }
            @{ Type = "toggle" }
        ) {
            $block = [notion_block]::ConvertFromObject((New-ApiBlock -Type $Type -Payload '{"rich_text":[],"color":"default"}'))

            $block.addChildren(@([notion_divider_block]::new(), [notion_paragraph_block]::new("child")))

            $block.has_children | Should -BeTrue
            $block.$Type.children.Count | Should -Be 2
            $block.$Type.children[1].paragraph.rich_text[0].plain_text | Should -Be "child"
        }

        It "Should keep children of blocks without a children field" {
            $block = [notion_child_page_block]::new()

            $block.addChild([notion_divider_block]::new())

            $block.has_children | Should -BeTrue
            $block.children[0] | Should -BeOfType "notion_divider_block"
        }
    }
}
