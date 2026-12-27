Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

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

Describe "Commands that create blocks" {
    InModuleScope $moduleName {
        $textBlocks = @(
            @{ command = "New-NotionBulletedListItemBlock"; type = "bulleted_list_item" }
            @{ command = "New-NotionCalloutBlock"; type = "callout" }
            @{ command = "New-NotionNumberedListItemBlock"; type = "numbered_list_item" }
            @{ command = "New-NotionParagraphBlock"; type = "paragraph" }
            @{ command = "New-NotionQuoteBlock"; type = "quote" }
            @{ command = "New-NotionToDoBlock"; type = "to_do" }
            @{ command = "New-NotionToggleBlock"; type = "toggle" }
        )

        It "<command> should send text, color and children" -ForEach $textBlocks {
            # blue has the value 0 and must not count as "not given"
            $block = & $command -RichText "Hello" -Color blue -Children (New-NotionDividerBlock)
            $request = $block.ToRequest() | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json

            $request.type | Should -Be $type
            $request.$type.rich_text[0].text.content | Should -Be "Hello"
            $request.$type.color | Should -Be "blue"
            $request.$type.children[0].type | Should -Be "divider"
        }

        It "<command> should keep the text if nothing else is given" -ForEach $textBlocks {
            $request = (& $command -RichText "Hello").ToRequest()
            $request.$type.rich_text[0].text.content | Should -Be "Hello"
            "$($request.$type.color)" | Should -Be "default"
        }

        It "<command> should create one block per object of the pipeline" -ForEach $textBlocks {
            $result = "one", "two" | & $command
            $result.ForEach({ $_.$type.rich_text[0].plain_text }) | Should -Be @("one", "two")
        }

        It "<command> should create an empty block without parameters" -ForEach $textBlocks {
            $request = (& $command).ToRequest()
            $request.type | Should -Be $type
            $request.$type.rich_text.Count | Should -Be 0
            "$((& $command -Color blue).$type.color)" | Should -Be "blue"
        }

        It "Should still accept the old parameter names" {
            (New-NotionToDoBlock -rich_text "a" -Checked).to_do.checked | Should -BeTrue
            (New-NotionHeadingBlock -Text "a" -Level 1 -is_toggleable).heading_1.is_toggleable | Should -BeTrue
            (New-NotionTableBlock -TableData @(, @("a")) -has_row_header -NoPivot).table.has_row_header | Should -BeTrue
            (New-NotionCodeBlock -Text "a").code.rich_text[0].plain_text | Should -Be "a"
        }

        It "Should make a heading with children toggleable" {
            $request = (New-NotionHeadingBlock -RichText "a" -Level 2 -Color blue -Children (New-NotionDividerBlock)).ToRequest()
            $request.heading_2.is_toggleable | Should -BeTrue
            $request.heading_2.children[0].type | Should -Be "divider"
            "$($request.heading_2.color)" | Should -Be "blue"
        }

        It "Should create columns from the pipeline" {
            $columns = "left", "right" | ForEach-Object { New-NotionParagraphBlock -RichText $_ | New-NotionColumnBlock }
            $request = ($columns | New-NotionColumnListBlock).ToRequest()
            $request.column_list.children.Count | Should -Be 2
            $request.column_list.children[1].column.children[0].paragraph.rich_text[0].text.content | Should -Be "right"
        }

        It "Should keep the width of a column, and send none if there is none" {
            (New-NotionColumnBlock -WidthRatio 0.25).ToRequest().column.width_ratio | Should -Be 0.25
            (New-NotionColumnBlock).ToRequest().column.PSObject.Properties.Name | Should -Not -Contain "width_ratio"
            $read = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "column"; column = [pscustomobject]@{ width_ratio = 0.5 } })
            $read.column.width_ratio | Should -Be 0.5
        }

        It "Should create a synced block and a copy of it" {
            $original = (New-NotionSyncedBlock -Children (New-NotionDividerBlock)).ToRequest()
            $original.synced_block.synced_from | Should -Be $null
            $original.synced_block.children[0].type | Should -Be "divider"
            (New-NotionSyncedBlock -SyncedFrom "block1").ToRequest().synced_block.synced_from.block_id | Should -Be "block1"
        }

        It "<command> should create a block from a URL, with and without a caption" -ForEach @(
            @{ command = "New-NotionPdfBlock"; type = "pdf" }, @{ command = "New-NotionVideoBlock"; type = "video" }
            @{ command = "New-NotionImageBlock"; type = "image" }, @{ command = "New-NotionFileBlock"; type = "file" }
        ) {
            $request = (& $command -Url "https://example.com/x" -Caption "Example").ToRequest()
            $request.$type.external.url | Should -Be "https://example.com/x"
            $request.$type.caption[0].text.content | Should -Be "Example"
            (& $command "https://example.com/x").ToRequest().$type.external.url | Should -Be "https://example.com/x"
        }

        It "Should split a text with more than 2000 characters, and not in the middle of an emoji" {
            $text = ("a" * 1999) + "🌙" + ("b" * 2500)
            foreach ($texts in (New-NotionParagraphBlock -RichText $text).paragraph.rich_text, @(New-NotionRichText -Text $text -Annotations @{ bold = $true; color = "red" }))
            {
                $texts.Count | Should -Be 3
                $texts[0].text.content.Length | Should -Be 1999
                -join $texts.ForEach({ $_.text.content }) | Should -Be $text
            }
            $texts.ForEach({ $_.annotations.bold }) | Should -Be @($true, $true, $true)
        }

        It "Should turn numbers and dates into text" {
            (1..3 | New-NotionParagraphBlock).ForEach({ $_.paragraph.rich_text[0].text.content }) | Should -Be @("1", "2", "3")
            $day = [datetime]::new(2026, 12, 26)
            (New-NotionHeadingBlock -RichText $day -Level 1).heading_1.rich_text[0].text.content | Should -Be "2026-12-26"
        }

        It "Should throw for an object that is no text" {
            { New-NotionParagraphBlock -RichText ([pscustomobject]@{ a = 1 }) } | Should -Throw "*not a rich text object*"
        }

        Context "<command> with a file" -ForEach @(
            @{ command = "New-NotionImageBlock"; type = "image" }, @{ command = "New-NotionFileBlock"; type = "file" }
            @{ command = "New-NotionPdfBlock"; type = "pdf" }, @{ command = "New-NotionVideoBlock"; type = "video" }
            @{ command = "New-NotionAudioBlock"; type = "audio" }
        ) {
            It "Should recognize <name> without -File, and from the pipeline" -ForEach @(
                @{ name = "a file object"; value = { New-NotionFile -Type external -Url "https://example.com/a" } }
                @{ name = "a hashtable"; value = { @{ type = "external"; external = @{ url = "https://example.com/a" } } } }
                @{ name = "an object with the file in the field of the type"; value = { [pscustomobject]@{ $type = New-NotionFile -Type external -Url "https://example.com/a" } } }
                @{ name = "a URL"; value = { "https://example.com/a" } }
                @{ name = "a URI"; value = { [uri]"https://example.com/a" } }
            ) {
                $file = & $value
                (& $command $file).$type.external.url | Should -Be "https://example.com/a"
                ($file | & $command).$type.external.url | Should -Be "https://example.com/a"
            }

            It "Should throw for <name>" -ForEach @(
                @{ name = "a number"; value = { 5 } }
                @{ name = "an object that is no file"; value = { [pscustomobject]@{ a = 1 } } }
                @{ name = "a text that is no URL"; value = { "a.png" } }
            ) {
                $file = & $value
                { & $command $file } | Should -Throw "*file*URL*"
            }

            It "Should throw if -Url gets a file" {
                { & $command -Url (New-NotionFile -Type external -Url "https://example.com/a") } | Should -Throw "*file*URL*"
            }
        }

        It "Should know New-NotionTextBlock, the old name of New-NotionParagraphBlock" {
            $block = New-NotionTextBlock "a" "red"
            $block.paragraph.rich_text[0].plain_text | Should -Be "a"
            $block.paragraph.color | Should -Be "red"
        }

        It "Should take the color of a to-do without its name, as before" {
            (New-NotionToDoBlock "a" "red").to_do.color | Should -Be "red"
        }
    }
}
