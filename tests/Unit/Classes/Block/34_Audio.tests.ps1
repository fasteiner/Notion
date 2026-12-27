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

Describe "notion_audio_block" {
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

    It "reads an audio block as the API returns it" {
        $json = '{"object":"block","id":"b1","type":"audio","has_children":false,"audio":{"caption":[{"type":"text","text":{"content":"Interview","link":null},"plain_text":"Interview"}],"type":"external","external":{"url":"https://example.com/sample.mp3"}}}'
        $block = Read-ApiBlock $json
        $block | Should -BeOfType [notion_audio_block]
        $block.id | Should -Be "b1"
        $block.type | Should -Be "audio"
        $block.audio | Should -BeOfType [notion_external_file]
        $block.audio.external.url | Should -Be "https://example.com/sample.mp3"
        $block.audio.caption[0].plain_text | Should -Be "Interview"
    }

    It "reads a file hosted by Notion" {
        $json = '{"type":"audio","audio":{"type":"file","file":{"url":"https://example.com/a.mp3","expiry_time":"2026-01-01T10:00:00.000Z"}}}'
        $block = Read-ApiBlock $json
        $block.audio | Should -BeOfType [notion_hosted_file]
        $block.audio.file.url | Should -Be "https://example.com/a.mp3"
    }

    It "is created from a URL" {
        $block = [notion_audio_block]::new("https://example.com/sample.mp3")
        $block.audio.external.url | Should -Be "https://example.com/sample.mp3"
    }

    It "returns a notion_audio_block unchanged" {
        $block = [notion_audio_block]::new("https://example.com/sample.mp3")
        [object]::ReferenceEquals([notion_audio_block]::ConvertFromObject($block), $block) | Should -BeTrue
    }
}
