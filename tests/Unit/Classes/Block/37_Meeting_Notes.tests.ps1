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

Describe "Meeting notes" {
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
        $content = '{"is_full_page":false,"title":[{"type":"text","text":{"content":"Team Sync","link":null},"plain_text":"Team Sync"}],"status":"notes_ready","children":{"summary_block_id":"s1","notes_block_id":"n1","transcript_block_id":"t1"},"calendar_event":{"attendees":["u1","u2"],"start_time":"2026-02-24T10:00:00.000Z","end_time":"2026-02-24T10:45:00.000Z"},"recording":{"start_time":"2026-02-24T10:01:00.000Z","end_time":"2026-02-24T10:44:00.000Z"}}'
    }

    It "reads a <Type> block" -ForEach @(
        @{ Type = "meeting_notes"; Class = "notion_meeting_notes_block" }
        @{ Type = "transcription"; Class = "notion_transcription_block" }
    ) {
        $json = '{{"id":"b1","type":"{0}","has_children":true,"{0}":{1}}}' -f $Type, $content
        $block = Read-ApiBlock $json
        $block.GetType().Name | Should -Be $Class
        $block.type | Should -Be $Type
        $notes = $block.$Type
        $notes.is_full_page | Should -BeFalse
        $notes.title[0].plain_text | Should -Be "Team Sync"
        $notes.status | Should -Be "notes_ready"
        $notes.children.summary_block_id | Should -Be "s1"
        $notes.children.notes_block_id | Should -Be "n1"
        $notes.children.transcript_block_id | Should -Be "t1"
        $notes.calendar_event.attendees | Should -Be @("u1", "u2")
        $notes.calendar_event.start_time | Should -Be "2026-02-24T10:00:00.000Z"
        $notes.calendar_event.end_time | Should -Be "2026-02-24T10:45:00.000Z"
        $notes.recording.start_time | Should -Be "2026-02-24T10:01:00.000Z"
        $notes.recording.end_time | Should -Be "2026-02-24T10:44:00.000Z"
    }

    It "reads a meeting that has only just begun" {
        $json = '{"type":"meeting_notes","meeting_notes":{"is_full_page":true}}'
        $notes = (Read-ApiBlock $json).meeting_notes
        $notes.is_full_page | Should -BeTrue
        $notes.status | Should -BeNullOrEmpty
        $notes.title.Count | Should -Be 0
        $notes.children | Should -BeNullOrEmpty
        $notes.calendar_event | Should -BeNullOrEmpty
        $notes.recording | Should -BeNullOrEmpty
    }
}
