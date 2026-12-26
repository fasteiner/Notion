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

Describe "Blocks that can only be read" {
    BeforeAll {
        $script:content = '{"is_full_page":false,"title":[],"status":"notes_ready","children":{"summary_block_id":"s1","notes_block_id":"n1","transcript_block_id":"t1"}}'
    }

    It "leaves <Type> out of a request and sends the other blocks" -ForEach @(
        @{ Type = "meeting_notes" }
        @{ Type = "transcription" }
        @{ Type = "custom_block" }
    ) {
        $json = $Type -eq "custom_block" ? '{"title":"Tasks","data_sources":[]}' : $content
        $page = '[{"id":"b1","type":"' + $Type + '","' + $Type + '":' + $json + '},{"id":"b2","type":"paragraph","paragraph":{"rich_text":[{"type":"text","text":{"content":"stays"}}]}}]'
        $request, $warnings = InModuleScope $moduleName -Parameters @{ Page = $page } {
            $blocks = @(($Page | ConvertFrom-Json).ForEach({ [notion_block]::ConvertFromObject($_) }))
            $result = @(ConvertTo-NotionBlockRequest -Block $blocks -WarningVariable warnings -WarningAction SilentlyContinue)
            , $result
            , $warnings
        }
        @($request).Count | Should -Be 1
        $request[0].type | Should -Be "paragraph"
        "$warnings" | Should -Match $Type
    }

    It "returns no ids as the children of <_>" -ForEach "meeting_notes", "transcription" {
        $block = [notion_block]::ConvertFromObject(('{"id":"b1","type":"' + $_ + '","' + $_ + '":' + $content + '}' | ConvertFrom-Json))
        $block.GetChildren().Count | Should -Be 0
        $block.addChild([notion_divider_block]::new())
        $block.GetChildren().Count | Should -Be 1
        $block.$_.children.summary_block_id | Should -Be "s1"
    }
}
