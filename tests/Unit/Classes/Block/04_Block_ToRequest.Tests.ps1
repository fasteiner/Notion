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

Describe "notion_block.ToRequest()" {
    InModuleScope $moduleName {
        BeforeAll {
            function ConvertTo-TestJson
            {
                param ($InputObject)
                return $InputObject | ConvertTo-Json -Depth 20 -EnumsAsStrings -Compress | ConvertFrom-Json
            }
        }

        It "Should contain only object, type and the field of the type" {
            $block = [notion_block]::ConvertFromObject([pscustomobject]@{
                    object = "block"; id = "1"; type = "paragraph"; archived = $false; in_trash = $false; has_children = $false
                    parent = @{ type = "page_id"; page_id = "2" }; created_time = "2024-01-01T00:00:00.000Z"; created_by = @{ object = "user"; id = "3" }
                    paragraph = @{ color = "red"; rich_text = @(@{ type = "text"; text = @{ content = "Hello" }; plain_text = "Hello" }) }
                })
            $request = ConvertTo-TestJson $block.ToRequest()

            $request.PSObject.Properties.Name | Sort-Object | Should -Be @("object", "paragraph", "type")
            $request.type | Should -Be "paragraph"
            $request.paragraph.color | Should -Be "red"
            $request.paragraph.rich_text[0].text.content | Should -Be "Hello"
        }

        It "Should send an empty text as an empty list" {
            $request = [notion_paragraph_block]::new().ToRequest()
            $request.paragraph.PSObject.Properties.Name | Should -Contain "rich_text"
            $request.paragraph.rich_text.Count | Should -Be 0
        }

        It "Should send an emptied caption of a <type> block as an empty list, so that Notion clears it" -ForEach @(
            @{ type = "bookmark"; content = @{ url = "https://example.com" } }
            @{ type = "code"; content = @{ language = "powershell"; rich_text = @() } }
            @{ type = "file"; content = @{ type = "external"; name = "a.txt"; external = @{ url = "https://example.com/a.txt" } } }
            @{ type = "image"; content = @{ type = "external"; external = @{ url = "https://example.com/a.png" } } }
            @{ type = "pdf"; content = @{ type = "external"; external = @{ url = "https://example.com/a.pdf" } } }
            @{ type = "video"; content = @{ type = "external"; external = @{ url = "https://example.com/a.mp4" } } }
        ) {
            $content.caption = @(@{ type = "text"; text = @{ content = "cap" }; plain_text = "cap" })
            $block = [notion_block]::ConvertFromObject(([pscustomobject]@{ object = "block"; id = "1"; type = $type; $type = $content } | ConvertTo-Json -Depth 9 | ConvertFrom-Json))
            $block.ToRequest().$type.caption[0].text.content | Should -Be "cap"

            $block.$type.caption = @()
            $request = $block.ToRequest().$type
            $request.PSObject.Properties.Name | Should -Contain "caption"
            $request.caption.Count | Should -Be 0
        }

        It "Should put the children into the field of the type, on every level" {
            $inner = New-NotionToggleBlock -RichText "inner"
            $inner.children = @(New-NotionDividerBlock)
            $outer = New-NotionToggleBlock -RichText "outer"
            $outer.toggle.children = @(New-NotionParagraphBlock -RichText "first")
            $outer.children = @($inner)
            $request = ConvertTo-TestJson $outer.ToRequest()

            $request.PSObject.Properties.Name | Should -Not -Contain "children"
            $request.toggle.children.type | Should -Be @("paragraph", "toggle")
            $request.toggle.children[1].toggle.children[0].type | Should -Be "divider"
        }

        It "Should not send the expiry time of files and icons hosted by Notion" {
            $hosted = @{ type = "file"; file = @{ url = "https://example.com/a.png"; expiry_time = "2024-01-01T00:00:00.000Z" } }
            $image = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "image"; image = $hosted })
            $callout = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "callout"; callout = @{ rich_text = @(); color = "default"; icon = $hosted } })

            foreach ($file in $image.ToRequest().image.file, $callout.ToRequest().callout.icon.file)
            {
                $file.url | Should -Be "https://example.com/a.png"
                $file.PSObject.Properties.Name | Should -Not -Contain "expiry_time"
            }
            $image.image.file.expiry_time | Should -Not -BeNullOrEmpty
        }

        It "Should send every cell of a table, also empty cells and cells with several texts" {
            $row = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "table_row"; table_row = @{ cells = @() } })
            $row.table_row.cells = @(
                [rich_text[]]@([rich_text_text]::new("a"), [rich_text_text]::new("b")), [rich_text[]]@(), [rich_text[]]@([rich_text_text]::new("c"))
            )
            $cells = (ConvertTo-TestJson $row.ToRequest()).table_row.cells

            $cells.Count | Should -Be 3
            $cells[0].text.content | Should -Be @("a", "b")
            $cells[1].Count | Should -Be 0
            $cells[2][0].text.content | Should -Be "c"
        }

        It "Should send the rows inside the table" {
            $request = ConvertTo-TestJson (New-NotionTableBlock -TableData @(@("a", "b"), @("1", ""))).ToRequest()
            $request.table.table_width | Should -Be 2
            $request.table.children.type | Should -Be @("table_row", "table_row")
            $request.table.children[1].table_row.cells.Count | Should -Be 2
        }

        It "Should send an explicit null for an original synced block" {
            $json = (New-NotionSyncedBlock).ToRequest() | ConvertTo-Json -Depth 5 -Compress -EnumsAsStrings
            $json | Should -BeLike '*"synced_block":{"synced_from":null}*'
        }
    }
}
