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

Describe "notion_tab_block" {
    BeforeAll {
        # The type-specific part of a block inside a complete API response
        function Read-ApiBlock
        {
            param ([string] $Json)
            $response = $Json | ConvertFrom-Json
            $user = [PSCustomObject]@{ object = "user"; id = "u1" }
            $response | Add-Member -NotePropertyMembers @{
                object           = "block"
                parent           = [PSCustomObject]@{ type = "page_id"; page_id = "p1" }
                created_time     = "2026-01-01T10:00:00.000Z"
                last_edited_time = "2026-01-01T10:00:00.000Z"
                created_by       = $user
                last_edited_by   = $user
                archived         = $false
                in_trash         = $false
            } -Force
            [notion_block]::ConvertFromObject($response)
        }
    }

    It "reads the empty object the API returns" {
        $block = Read-ApiBlock '{"id":"b1","type":"tab","has_children":true,"tab":{}}'
        $block | Should -BeOfType [notion_tab_block]
        $block.has_children | Should -BeTrue
        $block.tab.children.Count | Should -Be 0
    }

    It "reads the icon of a tab from its paragraph" {
        $json = '{"type":"paragraph","paragraph":{"rich_text":[],"color":"default","icon":{"type":"emoji","emoji":"📋"}}}'
        $tab = Read-ApiBlock $json
        $tab.paragraph.icon | Should -BeOfType [notion_emoji]
        $tab.paragraph.icon.emoji | Should -Be "📋"
    }

    It "leaves the icon of a paragraph without one empty" {
        $json = '{"type":"paragraph","paragraph":{"rich_text":[],"color":"default"}}'
        (Read-ApiBlock $json).paragraph.icon | Should -BeNullOrEmpty
    }

    It "keeps the order of its tabs" {
        $block = [notion_tab_block]::new(@([notion_paragraph_block]::new("One"), [notion_paragraph_block]::new("Two")))
        $block.addTab([notion_paragraph_block]::new("Three"))
        $block.tab.children.paragraph.rich_text.plain_text | Should -Be @("One", "Two", "Three")
    }

    It "refuses a block that is not a paragraph" {
        { [notion_tab_block]::new(@([notion_divider_block]::new())) } | Should -Throw "*Only paragraph blocks*"
    }
}
