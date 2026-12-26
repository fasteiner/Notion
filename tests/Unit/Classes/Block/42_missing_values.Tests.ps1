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

Describe "What Notion leaves empty stays null and does not become an empty text" {
    BeforeAll {
        function Assert-Null
        {
            param ($Object, [string[]] $Name)
            foreach ($item in $Name)
            {
                $null -eq $Object.$item | Should -BeTrue -Because "'$item' has no value, but is '$($Object.$item)'"
            }
        }
        function Read-Block
        {
            param ([string] $Json)
            [notion_block]::ConvertFromObject(($Json | ConvertFrom-Json))
        }
    }

    It "keeps the empty fields of <Type>" -ForEach @(
        @{ Type = "meeting_notes" }
        @{ Type = "transcription" }
    ) {
        $content = '{"is_full_page":false,"children":{"summary_block_id":null,"notes_block_id":"n1"},"calendar_event":{"start_time":"2026-02-24T10:00:00.000Z","end_time":null},"recording":{"start_time":"2026-02-24T10:00:00.000Z","end_time":null}}'
        $notes = (Read-Block ('{"id":"b1","type":"' + $Type + '","' + $Type + '":' + $content + '}')).$Type
        Assert-Null $notes "status"
        Assert-Null $notes.children "summary_block_id", "transcript_block_id"
        Assert-Null $notes.calendar_event "end_time", "event_id"
        Assert-Null $notes.recording "end_time"
        $notes.recording.start_time | Should -Be "2026-02-24T10:00:00.000Z"
        $notes.children.notes_block_id | Should -Be "n1"
    }

    It "keeps the empty fields of a custom block" {
        $block = Read-Block '{"id":"b1","type":"custom_block","custom_block":{"title":null,"data_sources":[{"key":"k","data_source_id":null}]}}'
        Assert-Null $block.custom_block "title", "definition_id"
        Assert-Null $block.custom_block.data_sources[0] "data_source_id"
    }

    It "keeps the ids of the other targets of a link empty" {
        $block = Read-Block '{"id":"b1","type":"link_to_page","link_to_page":{"type":"page_id","page_id":"p1"}}'
        Assert-Null $block.link_to_page "database_id", "comment_id"
    }

    It "keeps the empty fields of a place" {
        $json = '{"Office":{"id":"a","type":"place","place":{"lat":1,"lon":2,"name":null,"address":null,"aws_place_id":null,"google_place_id":null}}}'
        $place = [notion_pageproperties]::ConvertFromObject(($json | ConvertFrom-Json))["Office"].place
        Assert-Null $place "name", "address", "aws_place_id", "google_place_id"
        $place.lat | Should -Be 1
    }
}
