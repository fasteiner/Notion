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

Describe "Update-NotionBlock" {
    InModuleScope $moduleName {
        BeforeEach {
            Mock Invoke-NotionApiCall { [pscustomobject]@{ object = "block"; id = "b1"; type = "divider"; divider = @{} } }
        }

        It "Should not send the width and the rows of a table" {
            $table = New-NotionTableBlock -TableData @(, @("a", "b"))
            $table.id = "b1"
            $null = $table | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $uri -eq "/blocks/b1" -and $method -eq "PATCH" -and -not $body.table.PSObject.Properties["table_width"] -and -not $body.table.PSObject.Properties["children"]
            }
        }

        It "Should not send <missing> of a <type> that was not given" -ForEach @(
            @{ type = "to_do"; content = @{}; missing = "color", "checked" }
            @{ type = "to_do"; content = @{ checked = $true }; missing = @("color") }
            @{ type = "paragraph"; content = @{ color = $null }; missing = @("color") }
            @{ type = "heading_2"; content = @{}; missing = "color", "is_toggleable" }
            @{ type = "callout"; content = @{}; missing = "color", "icon" }
            @{ type = "code"; content = @{}; missing = "caption", "language" }
        ) {
            $content.rich_text = @(@{ type = "text"; text = @{ content = "New" } })
            [notion_block]::ConvertFromObject(@{ id = "b1"; type = $type; $type = $content }) | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $names = $body.$type.PSObject.Properties.Name
                "rich_text" -in $names -and -not $missing.Where({ $_ -in $names }) -and ($null -eq $content.checked -or $body.$type.checked -eq $true)
            }
        }

        It "Should not send <missing> of a <type> from <command> without them" -ForEach @(
            @{ command = "New-NotionParagraphBlock"; type = "paragraph"; given = @{ RichText = "a" }; missing = @("color") }
            @{ command = "New-NotionToDoBlock"; type = "to_do"; given = @{ RichText = "a" }; missing = "color", "checked" }
            @{ command = "New-NotionQuoteBlock"; type = "quote"; given = @{ RichText = "a" }; missing = @("color") }
            @{ command = "New-NotionToggleBlock"; type = "toggle"; given = @{ RichText = "a" }; missing = @("color") }
            @{ command = "New-NotionCalloutBlock"; type = "callout"; given = @{ RichText = "a" }; missing = "color", "icon" }
            @{ command = "New-NotionBulletedListItemBlock"; type = "bulleted_list_item"; given = @{ RichText = "a" }; missing = @("color") }
            @{ command = "New-NotionNumberedListItemBlock"; type = "numbered_list_item"; given = @{ RichText = "a" }; missing = @("color") }
            @{ command = "New-NotionHeadingBlock"; type = "heading_2"; given = @{ RichText = "a"; Level = 2 }; missing = "color", "is_toggleable" }
            @{ command = "New-NotionCodeBlock"; type = "code"; given = @{ RichText = "a" }; missing = "language", "caption" }
            @{ command = "New-NotionTableOfContentsBlock"; type = "table_of_contents"; given = @{}; missing = @("color") }
            @{ command = "New-NotionBookmarkBlock"; type = "bookmark"; given = @{ Url = "https://example.com" }; missing = @("caption") }
            @{ command = "New-NotionEmbedBlock"; type = "embed"; given = @{ Url = "https://example.com" }; missing = @("caption") }
            @{ command = "New-NotionImageBlock"; type = "image"; given = @{ Url = "https://example.com/a.png" }; missing = @("caption") }
            @{ command = "New-NotionVideoBlock"; type = "video"; given = @{ Url = "https://example.com/a.mp4" }; missing = @("caption") }
            @{ command = "New-NotionPdfBlock"; type = "pdf"; given = @{ Url = "https://example.com/a.pdf" }; missing = @("caption") }
            @{ command = "New-NotionAudioBlock"; type = "audio"; given = @{ Url = "https://example.com/a.mp3" }; missing = @("caption") }
            @{ command = "New-NotionFileBlock"; type = "file"; given = @{ Url = "https://example.com/a.zip" }; missing = @("caption") }
            @{ command = "New-NotionTableBlock"; type = "table"; given = @{ TableData = @(@("a", "b"), @("c", "d")) }; missing = "has_column_header", "has_row_header" }
        ) {
            $block = & $command @given
            $block.id = "b1"
            $block | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $names = $body.$type.PSObject.Properties.Name
                -not $missing.Where({ $_ -in $names }) -and ($type -in "table", "table_of_contents" -or @($names).Where({ $_ }).Count -gt 0)
            }
            # A new block is sent as before
            $new = $block.ToRequest().$type
            foreach ($name in $missing.Where({ $_ -notin "icon", "caption" }))
            {
                $new.PSObject.Properties.Name | Should -Contain $name
            }
        }

        It "Should send the default if it was given: <command>" -ForEach @(
            @{ command = "New-NotionParagraphBlock"; type = "paragraph"; given = @{ RichText = "a"; Color = "default" }; field = "color"; expected = "default" }
            @{ command = "New-NotionToDoBlock"; type = "to_do"; given = @{ RichText = "a"; Checked = $false }; field = "checked"; expected = "False" }
            @{ command = "New-NotionCodeBlock"; type = "code"; given = @{ RichText = "a"; Language = "plain text" }; field = "language"; expected = "plain text" }
            @{ command = "New-NotionHeadingBlock"; type = "heading_1"; given = @{ RichText = "a"; Level = 1; Toggleable = $false }; field = "is_toggleable"; expected = "False" }
            @{ command = "New-NotionTableBlock"; type = "table"; given = @{ TableData = @(@{ a = 1 }, @{ a = 2 }) }; field = "has_column_header"; expected = "True" }
        ) {
            $block = & $command @given
            $block.id = "b1"
            $block | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { "$($body.$type.$field)" -eq $expected }
        }

        It "Should send an empty text of a new block, and a color that was set later" {
            $block = New-NotionParagraphBlock
            $block.id = "b1"
            $block.paragraph.color = "red"
            $block | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $body.paragraph.PSObject.Properties["rich_text"] -and $body.paragraph.rich_text.Count -eq 0 -and "$($body.paragraph.color)" -eq "red"
            }
        }

        It "Should keep the caption of a file that was given" {
            $file = [notion_file]::Create("external", $null, "Caption", "https://example.com/a.png", $null)
            $block = New-NotionImageBlock -File $file
            $block.id = "b1"
            $block | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $body.image.caption[0].text.content -eq "Caption" }
        }

        It "Should send that a synced block is the original: <name>" -ForEach @(
            @{ name = "as Notion returns it"; content = @{ synced_from = $null } }
            @{ name = "without the field"; content = @{} }
        ) {
            [notion_block]::ConvertFromObject(@{ id = "b1"; type = "synced_block"; synced_block = $content }) | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $field = $body.synced_block.PSObject.Properties["synced_from"]
                $field -and $null -eq $field.Value
            }
        }

        It "Should send the content of a <type> in its short form" -ForEach @(
            @{ type = "bookmark"; content = "https://new.example"; expected = "https://new.example" }
            @{ type = "embed"; content = "https://new.example"; expected = "https://new.example" }
            @{ type = "table_row"; content = @("new", "b"); expected = "new" }
        ) {
            [notion_block]::ConvertFromObject(@{ id = "b1"; type = $type; $type = $content }) | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                ($type -eq "table_row" ? $body.$type.cells[0][0].text.content : $body.$type.url) -eq $expected -and -not $body.$type.PSObject.Properties["caption"]
            }
        }

        It "Should not delete the caption of a bookmark that was not given" {
            [notion_block]::ConvertFromObject(@{ id = "b1"; type = "bookmark"; bookmark = @{ url = "https://example.com" } }) | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $body.bookmark.url -eq "https://example.com" -and -not $body.bookmark.PSObject.Properties["caption"]
            }
        }

        It "Should send a field that was set later or given" {
            $block = [notion_block]::ConvertFromObject(@{ id = "b1"; type = "to_do"; to_do = @{ rich_text = @(); checked = $false } })
            $block.to_do.color = "red"
            $block | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                "$($body.to_do.color)" -eq "red" -and $body.to_do.checked -eq $false -and $body.to_do.rich_text.Count -eq 0
            }
        }

        It "Should say why an incomplete block cannot be sent, and send nothing" {
            $partial = [notion_block]::ConvertFromObject(@{ id = "b1"; type = "to_do"; to_do = @{ checked = $true } })
            $partial | Update-NotionBlock -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Should -Invoke Invoke-NotionApiCall -Times 0 -Exactly
            "$($problem[-1])" | Should -BeLike "*b1*to_do*rich_text*-Properties*"
            { $partial | Update-NotionBlock -ErrorAction Stop } | Should -Throw -ErrorId "BlockNotReadable,Update-NotionBlock"
        }

        It "Should name the type of a block the module does not know, and send nothing" {
            [notion_block]::ConvertFromObject(@{ id = "b1"; type = "something_new"; something_new = @{ a = 1 } }) | Update-NotionBlock -ErrorVariable problem -ErrorAction SilentlyContinue
            Should -Invoke Invoke-NotionApiCall -Times 0 -Exactly
            "$problem" | Should -BeLike "*something_new*-Properties*"
        }

        It "Should send nothing with -WhatIf" {
            Update-NotionBlock -BlockId "b1" -Properties @{ divider = @{} } -WhatIf | Should -BeNullOrEmpty
            Should -Invoke Invoke-NotionApiCall -Times 0 -Exactly
        }

        It "Should return nothing if the request fails" {
            Mock Invoke-NotionApiCall { return $null }
            Update-NotionBlock -BlockId "b1" -Properties @{ divider = @{} } | Should -BeNullOrEmpty
        }
    }
}
