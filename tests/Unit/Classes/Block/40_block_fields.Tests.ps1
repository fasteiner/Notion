Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path
    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)
    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop
}

Describe "Fields of existing block types" {
    BeforeAll {
        # The block as Notion gets it
        function Get-Request
        {
            param ($Block)
            $Block.ToRequest() | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -AsHashtable
        }
        function Read-Block
        {
            param ([string] $Json)
            [notion_block]::ConvertFromObject(($Json | ConvertFrom-Json))
        }
    }

    Context "Numbered list item" {
        It "reads the start and the format of the list" {
            $block = Read-Block '{"type":"numbered_list_item","numbered_list_item":{"rich_text":[],"color":"default","list_start_index":5,"list_format":"letters"}}'
            $block.numbered_list_item.list_start_index | Should -Be 5
            $block.numbered_list_item.list_format | Should -Be "letters"
        }

        It "leaves them empty when Notion does not send them" {
            $block = Read-Block '{"type":"numbered_list_item","numbered_list_item":{"rich_text":[],"color":"default"}}'
            $null -eq $block.numbered_list_item.list_start_index | Should -BeTrue
            $null -eq $block.numbered_list_item.list_format | Should -BeTrue
        }

        It "does not send them, because Notion refuses them" {
            $request = Get-Request (Read-Block '{"type":"numbered_list_item","numbered_list_item":{"rich_text":[],"color":"red","list_start_index":5,"list_format":"letters"}}')
            $request.numbered_list_item.color | Should -Be "red"
            $request.numbered_list_item.Keys | Should -Not -Contain "list_start_index"
            $request.numbered_list_item.Keys | Should -Not -Contain "list_format"
        }
    }

    Context "Column" {
        It "keeps the width from JSON to class to request" {
            $request = Get-Request (Read-Block '{"type":"column","column":{"width_ratio":0.25}}')
            $request.column.width_ratio | Should -Be 0.25
        }

        It "sends no width when none is set" {
            (Get-Request ([notion_column_block]::new())).column.Keys | Should -Not -Contain "width_ratio"
        }

        It "creates a column with a width" {
            $request = Get-Request (New-NotionColumnBlock -Children (New-NotionDividerBlock) -WidthRatio 0.75)
            $request.column.width_ratio | Should -Be 0.75
            $request.column.children.Count | Should -Be 1
        }

        It "refuses the width <_>" -ForEach 0, 1, -0.5, 25 {
            { New-NotionColumnBlock -Children (New-NotionDividerBlock) -WidthRatio $_ } | Should -Throw "*between 0 and 1*"
        }
    }

    Context "Synced block" {
        It "keeps the source of a copy from JSON to class to request" {
            $request = Get-Request (Read-Block '{"type":"synced_block","synced_block":{"synced_from":{"type":"block_id","block_id":"b1"}}}')
            $request.synced_block.synced_from.type | Should -Be "block_id"
            $request.synced_block.synced_from.block_id | Should -Be "b1"
        }

        It "creates an original with content" {
            $request = Get-Request (New-NotionSyncedBlock -Children (New-NotionParagraphBlock -RichText "Shared"))
            $request.synced_block.ContainsKey("synced_from") | Should -BeTrue
            $null -eq $request.synced_block.synced_from | Should -BeTrue
            $request.synced_block.children[0].paragraph.rich_text[0].text.content | Should -Be "Shared"
        }

        It "creates a copy from an id" {
            (Get-Request (New-NotionSyncedBlock -SyncedFrom "b1")).synced_block.synced_from.block_id | Should -Be "b1"
        }

        It "creates a copy of an original from the pipeline" {
            $original = Read-Block '{"id":"b1","type":"synced_block","synced_block":{"synced_from":null}}'
            (Get-Request ($original | New-NotionSyncedBlock)).synced_block.synced_from.block_id | Should -Be "b1"
        }

        It "points the copy of a copy to the original" {
            $copy = Read-Block '{"id":"b2","type":"synced_block","synced_block":{"synced_from":{"type":"block_id","block_id":"b1"}}}'
            (Get-Request (New-NotionSyncedBlock -SyncedFrom $copy)).synced_block.synced_from.block_id | Should -Be "b1"
        }

        It "refuses <Case> as the source" -ForEach @(
            @{ Case = "a synced block that is not in Notion yet"; Source = { New-NotionSyncedBlock } }
            @{ Case = "a block of another type"; Source = { Read-Block '{"id":"p1","type":"paragraph","paragraph":{"rich_text":[]}}' } }
        ) {
            $source = & $Source
            { New-NotionSyncedBlock -SyncedFrom $source } | Should -Throw
        }
    }
}
