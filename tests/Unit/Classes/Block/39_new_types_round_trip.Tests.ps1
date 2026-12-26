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

Describe "New block types: JSON to class to JSON" {
    BeforeAll {
        # Every value of the original must be in the result. The classes may add empty fields.
        function Assert-Contained
        {
            param ($Expected, $Actual, [string] $Path)
            if ($Expected -is [System.Management.Automation.PSCustomObject])
            {
                foreach ($property in $Expected.PSObject.Properties)
                {
                    Assert-Contained $property.Value $Actual.($property.Name) "$Path.$($property.Name)"
                }
            }
            elseif ($Expected -is [array])
            {
                @($Actual).Count | Should -Be $Expected.Count -Because "$Path must keep all entries"
                for ($i = 0; $i -lt $Expected.Count; $i++)
                {
                    Assert-Contained $Expected[$i] @($Actual)[$i] "$Path[$i]"
                }
            }
            else
            {
                $Actual | Should -Be $Expected -Because "$Path must survive"
            }
        }
    }

    It "keeps the content of <Type>" -ForEach @(
        @{ Type = "audio"; Json = '{"caption":[{"type":"text","text":{"content":"cap"},"plain_text":"cap"}],"type":"external","external":{"url":"https://example.com/a.mp3"}}' }
        @{ Type = "heading_4"; Json = '{"rich_text":[{"type":"text","text":{"content":"h4"},"plain_text":"h4"}],"color":"red","is_toggleable":true}' }
        @{ Type = "tab"; Json = '{"children":[{"type":"paragraph","parent":{"type":"block_id","block_id":"b1"},"paragraph":{"rich_text":[{"type":"text","text":{"content":"Tab"},"plain_text":"Tab"}],"icon":{"type":"emoji","emoji":"📋"},"color":"default"}}]}' }
        @{ Type = "link_to_page"; Json = '{"type":"database_id","database_id":"11111111-1111-4111-8111-111111111111"}' }
        @{ Type = "meeting_notes"; Json = '{"is_full_page":true,"title":[{"type":"text","text":{"content":"Sync"},"plain_text":"Sync"}],"status":"notes_ready","children":{"summary_block_id":"s","notes_block_id":"n","transcript_block_id":"t"},"calendar_event":{"attendees":["u1","u2"],"start_time":"2026-02-24T10:00:00.000Z","end_time":"2026-02-24T10:45:00.000Z","event_id":"e"},"recording":{"start_time":"2026-02-24T10:01:00.000Z","end_time":"2026-02-24T10:44:00.000Z"}}' }
        @{ Type = "transcription"; Json = '{"is_full_page":false,"title":[],"status":"summary_in_progress","children":{"notes_block_id":"n"}}' }
        @{ Type = "custom_block"; Json = '{"title":"Tasks","definition_id":"d","data_sources":[{"key":"k","data_source_id":"ds","property_ids_by_key":{"done":"Q%7DwV"}}]}' }
    ) {
        $original = '{{"object":"block","id":"b1","parent":{{"type":"page_id","page_id":"p1"}},"type":"{0}","{0}":{1}}}' -f $Type, $Json | ConvertFrom-Json
        $block = InModuleScope $moduleName -Parameters @{ Value = $original } { [notion_block]::ConvertFromObject($Value) }

        $result = $block | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json
        $result.type | Should -Be $Type
        Assert-Contained $original.$Type $result.$Type $Type
    }
}
