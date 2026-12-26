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

Describe "notion_custom_block" {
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

    It "reads a custom block as the API returns it" {
        $json = '{"id":"b1","type":"custom_block","custom_block":{"title":"Project tasks","definition_id":"d1","data_sources":[{"key":"tasks","data_source_id":"ds1","property_ids_by_key":{"title":"title","done":"Q%7DwV"}}]}}'
        $block = Read-ApiBlock $json
        $block | Should -BeOfType [notion_custom_block]
        $block.custom_block.title | Should -Be "Project tasks"
        $block.custom_block.definition_id | Should -Be "d1"
        $block.custom_block.data_sources.Count | Should -Be 1
        $block.custom_block.data_sources[0].key | Should -Be "tasks"
        $block.custom_block.data_sources[0].data_source_id | Should -Be "ds1"
        $block.custom_block.data_sources[0].property_ids_by_key.done | Should -Be "Q%7DwV"
    }

    It "reads one without a definition and without data sources" {
        $json = '{"type":"custom_block","custom_block":{"title":"Empty","data_sources":[]}}'
        $block = Read-ApiBlock $json
        $block.custom_block.definition_id | Should -BeNullOrEmpty
        $block.custom_block.data_sources.Count | Should -Be 0
    }
}
