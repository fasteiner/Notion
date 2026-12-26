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

Describe "notion_heading_4_block" {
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

    It "reads a heading_4 block as the API returns it" {
        $json = '{"id":"b1","type":"heading_4","heading_4":{"rich_text":[{"type":"text","text":{"content":"Details","link":null},"plain_text":"Details"}],"color":"blue","is_toggleable":true}}'
        $block = Read-ApiBlock $json
        $block | Should -BeOfType [notion_heading_4_block]
        $block | Should -BeOfType [notion_heading_block]
        $block.type | Should -Be "heading_4"
        $block.heading_4.rich_text[0].plain_text | Should -Be "Details"
        $block.heading_4.color | Should -Be "blue"
        $block.heading_4.is_toggleable | Should -BeTrue
    }

    It "is created by level" {
        $block = [notion_heading_block]::Create(4, "Details", "red", $false)
        $block | Should -BeOfType [notion_heading_4_block]
        $block.heading_4.rich_text[0].plain_text | Should -Be "Details"
        $block.heading_4.color | Should -Be "red"
    }
}
