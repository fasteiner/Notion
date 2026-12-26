Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../.." | Convert-Path

    if (-not $ProjectName) {
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    Write-Debug "ProjectName: $ProjectName"
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop -PassThru
}

Describe "ConvertTo-NotionBlockRequest" {
    InModuleScope $moduleName {
        It "Should convert every block, without a warning" {
            $result = ConvertTo-NotionBlockRequest -Block (New-NotionDividerBlock), (New-NotionParagraphBlock -RichText "a") -WarningVariable warning
            $result.type | Should -Be @("divider", "paragraph")
            $warning | Should -BeNullOrEmpty
        }

        It "Should leave out blocks the API cannot create, on every level, and warn" {
            $toggle = New-NotionToggleBlock -RichText "t"
            $toggle.children = @([notion_child_page_block]::new("x"), (New-NotionDividerBlock))
            $result = @(ConvertTo-NotionBlockRequest -Block $toggle, ([notion_link_preview_block]::new("https://example.com")) -WarningVariable warning -WarningAction SilentlyContinue)

            $result.Count | Should -Be 1
            $result[0].toggle.children.type | Should -Be @("divider")
            "$warning" | Should -BeLike "2 block(s) left out*child_page, link_preview*"
        }

        It "Should name the original type of a block without a class" {
            $block = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "something_new"; id = "1"; something_new = @{ a = 1 } })
            ConvertTo-NotionBlockRequest -Block $block -WarningVariable warning -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            "$warning" | Should -BeLike "1 block(s) left out*something_new"
        }

        It "Should warn if a block has children that were not read, on every level" {
            $copied = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "toggle"; id = "1"; has_children = $true; toggle = @{ rich_text = @(); color = "default" } })
            $outer = New-NotionToggleBlock -RichText "t"
            $outer.children = @($copied)
            $result = @(ConvertTo-NotionBlockRequest -Block $copied, $outer -WarningVariable warning -WarningAction SilentlyContinue)

            $result.Count | Should -Be 2
            "$warning" | Should -BeLike "2 block(s) are sent without their children*toggle*"
        }

        It "Should not warn if the children were read" {
            $block = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "toggle"; id = "1"; has_children = $true; toggle = @{ rich_text = @(); color = "default" } })
            $block.children = @(New-NotionDividerBlock)
            $null = ConvertTo-NotionBlockRequest -Block $block -WarningVariable warning -WarningAction SilentlyContinue
            $warning | Should -BeNullOrEmpty
        }

        It "Should leave out a <type> whose children were not read, because the API rejects it without them" -ForEach @(
            @{ type = "table"; content = @{ table_width = 1 } }
            @{ type = "column_list"; content = @{} }
            @{ type = "tab"; content = @{} }
        ) {
            $copied = [notion_block]::ConvertFromObject([pscustomobject]@{ type = $type; id = "1"; has_children = $true; $type = $content })
            $outer = New-NotionToggleBlock -RichText "t"
            $outer.children = @($copied, (New-NotionDividerBlock))
            $result = @(ConvertTo-NotionBlockRequest -Block $copied, (New-NotionDividerBlock), $outer -WarningVariable warning -WarningAction SilentlyContinue)

            $result.type | Should -Be @("divider", "toggle")
            $result[1].toggle.children.type | Should -Be "divider"
            $warning.Count | Should -Be 1
            "$warning" | Should -BeLike "2 block(s) left out*not read*$type*Get-NotionBlock*"
        }

        It "Should leave out a column list if the content of <unread> of its two columns was not read" -ForEach @(
            @{ unread = 1 }
            @{ unread = 2 }
        ) {
            $columns = foreach ($number in 1, 2)
            {
                $content = $number -le $unread ? @{} : @{ children = @(@{ type = "divider"; divider = @{} }) }
                @{ type = "column"; id = "c$number"; has_children = $true; column = $content }
            }
            $list = [notion_block]::ConvertFromObject(@{ type = "column_list"; id = "l1"; has_children = $true; column_list = @{ children = $columns } })
            $result = @(ConvertTo-NotionBlockRequest -Block $list, (New-NotionDividerBlock) -WarningVariable warning -WarningAction SilentlyContinue)

            $result.type | Should -Be "divider"
            $warning.Count | Should -Be 1
            "$warning" | Should -BeLike "1 block(s) left out*not read*column_list*"
        }

        It "Should send a new table without rows, so that Notion reports the mistake" {
            $table = [notion_block]::ConvertFromObject(@{ type = "table"; table = @{ table_width = 1 } })
            (ConvertTo-NotionBlockRequest -Block $table).type | Should -Be "table"
        }

        It "Should return nothing for an empty list" {
            ConvertTo-NotionBlockRequest -Block @() | Should -BeNullOrEmpty
        }

        It "Should leave out a <type> hosted by Notion, which the API cannot create, and warn" -ForEach @(
            @{ type = "image" }, @{ type = "audio" }, @{ type = "video" }, @{ type = "pdf" }, @{ type = "file" }
        ) {
            $file = [notion_block]::ConvertFromObject([pscustomobject]@{
                    type = $type; id = "1"; $type = [pscustomobject]@{ type = "file"; name = "a"; caption = @(); file = [pscustomobject]@{ url = "https://example.com/a"; expiry_time = "2026-01-01T00:00:00.000Z" } }
                })
            $toggle = New-NotionToggleBlock -RichText "t" -Children $file, (New-NotionDividerBlock)
            $result = @(ConvertTo-NotionBlockRequest -Block $file, $toggle, (New-NotionParagraphBlock -RichText "a") -WarningVariable warning -WarningAction SilentlyContinue)

            $result.type | Should -Be @("toggle", "paragraph")
            $result[0].toggle.children.type | Should -Be "divider"
            "$warning" | Should -BeLike "2 file(s) hosted by Notion left out*$type*Send-NotionFile*"
        }

        It "Should keep files with an address on the internet" {
            $file = New-NotionImageBlock -Url "https://example.com/a.png"
            (ConvertTo-NotionBlockRequest -Block $file -WarningVariable warning).type | Should -Be "image"
            $warning | Should -BeNullOrEmpty
        }

        It "Should send a callout without an icon hosted by Notion, and warn" {
            $callout = [notion_block]::ConvertFromObject([pscustomobject]@{
                    type = "callout"; id = "1"; callout = [pscustomobject]@{ rich_text = @([pscustomobject]@{ type = "text"; text = @{ content = "a" }; plain_text = "a" }); color = "default"
                        icon = [pscustomobject]@{ type = "file"; file = [pscustomobject]@{ url = "https://example.com/a"; expiry_time = "2026-01-01T00:00:00.000Z" } } }
                })
            $result = ConvertTo-NotionBlockRequest -Block $callout -WarningVariable warning -WarningAction SilentlyContinue

            $result.callout.rich_text[0].text.content | Should -Be "a"
            $result.callout.PSObject.Properties.Name | Should -Not -Contain "icon"
            "$warning" | Should -BeLike "1 block(s) are sent without their icon*"
        }

        It "Should send an empty paragraph in a column whose blocks were all left out" {
            $file = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "image"; id = "1"; image = [pscustomobject]@{ type = "file"; file = [pscustomobject]@{ url = "https://example.com/a" } } })
            $list = New-NotionColumnListBlock -Children (New-NotionColumnBlock -Children $file), (New-NotionColumnBlock -Children (New-NotionDividerBlock))
            $columns = (ConvertTo-NotionBlockRequest -Block $list -WarningAction SilentlyContinue).column_list.children

            $columns.Count | Should -Be 2
            $columns[0].column.children.type | Should -Be "paragraph"
            $columns[0].column.children[0].paragraph.rich_text.Count | Should -Be 0
            $columns[1].column.children.type | Should -Be "divider"
        }

        It "Should send a tab without an icon hosted by Notion, and warn" {
            $tab = [notion_block]::ConvertFromObject([pscustomobject]@{
                    type = "paragraph"; id = "1"; paragraph = [pscustomobject]@{ rich_text = @(); icon = [pscustomobject]@{ type = "file"; file = [pscustomobject]@{ url = "https://example.com/a" } } }
                })
            $result = ConvertTo-NotionBlockRequest -Block (New-NotionTabBlock -Tab $tab) -WarningVariable warning -WarningAction SilentlyContinue

            $result.tab.children[0].paragraph.PSObject.Properties.Name | Should -Not -Contain "icon"
            "$warning" | Should -BeLike "1 block(s) are sent without their icon*"
        }

        It "Should leave out a tab block without tabs, because the API rejects it, and warn" {
            $result = @(ConvertTo-NotionBlockRequest -Block ([notion_tab_block]::new()), (New-NotionDividerBlock) -WarningVariable warning -WarningAction SilentlyContinue)
            $result.type | Should -Be "divider"
            "$warning" | Should -BeLike "1 block(s) left out*tab*"
        }
    }
}
