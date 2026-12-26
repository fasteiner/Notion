BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
    $manifest = Join-Path -Path @(Get-Module -Name Notion)[0].ModuleBase -ChildPath 'Notion.psd1'

    # Every example is a value as the API returns it:
    # https://developers.notion.com/reference/page-property-values
    $user = '{"object":"user","id":"c2f20311-9e54-4d11-8c79-7398424ae41e"}'
    $text = '{{"type":"text","text":{{"content":"{0}","link":null}},"annotations":{{"bold":{1},"italic":false,"strikethrough":false,"underline":false,"code":false,"color":"default"}},"plain_text":"{0}","href":null}}'
    $one = $text -f 'Launch ', 'false'
    $two = $text -f 'checklist', 'true'
    $option = '{"id":"ff8e9269-9579-47f7-8f6e-83a84716863c","name":"High","color":"red"}'
    $day = '{"start":"2026-09-15","end":null,"time_zone":null}'
    $examples = @(
        @{ Type = 'checkbox'; Case = 'checked'; Value = 'true' }
        @{ Type = 'created_by'; Case = 'a partial user'; Value = $user }
        @{ Type = 'created_time'; Case = 'a time'; Value = '"2026-09-01T09:00:00.000Z"' }
        @{ Type = 'date'; Case = 'a day'; Value = $day }
        @{ Type = 'date'; Case = 'a range of days'; Value = '{"start":"2026-09-15","end":"2026-09-18","time_zone":null}' }
        @{ Type = 'date'; Case = 'a time with an offset'; Value = '{"start":"2026-09-15T09:00:00.000-07:00","end":null,"time_zone":null}' }
        @{ Type = 'date'; Case = 'a named time zone'; Value = '{"start":"2026-09-15T09:00:00.000","end":null,"time_zone":"America/Los_Angeles"}' }
        @{ Type = 'date'; Case = 'empty'; Value = 'null' }
        @{ Type = 'email'; Case = 'an address'; Value = '"alex@example.com"' }
        @{ Type = 'email'; Case = 'empty'; Value = 'null' }
        @{ Type = 'files'; Case = 'an external file'; Value = '[{"name":"Project brief.pdf","type":"external","external":{"url":"https://example.com/project-brief.pdf"}}]' }
        @{ Type = 'files'; Case = 'empty'; Value = '[]' }
        @{ Type = 'formula'; Case = 'a number'; Value = '{"type":"number","number":16.5}' }
        @{ Type = 'formula'; Case = 'an empty number'; Value = '{"type":"number","number":null}' }
        @{ Type = 'formula'; Case = 'a text'; Value = '{"type":"string","string":"Ready"}' }
        @{ Type = 'formula'; Case = 'an empty text'; Value = '{"type":"string","string":null}' }
        @{ Type = 'formula'; Case = 'a boolean'; Value = '{"type":"boolean","boolean":true}' }
        @{ Type = 'formula'; Case = 'an empty boolean'; Value = '{"type":"boolean","boolean":null}' }
        @{ Type = 'formula'; Case = 'a date'; Value = "{`"type`":`"date`",`"date`":$day}" }
        @{ Type = 'formula'; Case = 'an empty date'; Value = '{"type":"date","date":null}' }
        @{ Type = 'formula'; Case = 'an unsupported result'; Value = '{"type":"unsupported","unsupported":{}}' }
        @{ Type = 'last_edited_by'; Case = 'a partial user'; Value = $user }
        @{ Type = 'last_edited_time'; Case = 'a time'; Value = '"2026-09-04T14:30:00.000Z"' }
        @{ Type = 'multi_select'; Case = 'an option'; Value = "[$option]" }
        @{ Type = 'multi_select'; Case = 'empty'; Value = '[]' }
        @{ Type = 'number'; Case = 'a fraction'; Value = '3.7' }
        @{ Type = 'number'; Case = 'zero'; Value = '0' }
        @{ Type = 'number'; Case = 'empty'; Value = 'null' }
        @{ Type = 'people'; Case = 'a partial user, a person, a bot and a group'
            Value = "[$user," + '{"object":"user","id":"d40e767c-d7af-4b18-a86d-55c61f1e39a4","type":"person","name":"Alex","avatar_url":null,"person":{"email":"alex@example.com"}},{"object":"user","id":"9a3b5ae0-c6e6-482d-b0e1-ed315ee6dc57","type":"bot","name":"Helper","avatar_url":null,"bot":{}},{"object":"group","id":"9a1c5bd4-7e2f-4b3a-8d6c-2f1e0a9b8c7d","name":"Engineering"}]'
        }
        @{ Type = 'people'; Case = 'empty'; Value = '[]' }
        @{ Type = 'phone_number'; Case = 'a number'; Value = '"+1 555 0100"' }
        @{ Type = 'phone_number'; Case = 'empty'; Value = 'null' }
        @{ Type = 'relation'; Case = 'a page'; Value = '[{"id":"dd456007-6c66-4bba-957e-ea501dcda3a6"}]' }
        @{ Type = 'relation'; Case = 'empty'; Value = '[]' }
        @{ Type = 'rich_text'; Case = 'several pieces'; Value = "[$one,$two]" }
        @{ Type = 'rich_text'; Case = 'empty'; Value = '[]' }
        @{ Type = 'rollup'; Case = 'a fraction'; Value = '{"type":"number","number":3.7,"function":"average"}' }
        @{ Type = 'rollup'; Case = 'an empty number'; Value = '{"type":"number","number":null,"function":"average"}' }
        @{ Type = 'rollup'; Case = 'a day'; Value = "{`"type`":`"date`",`"date`":$day,`"function`":`"earliest_date`"}" }
        @{ Type = 'rollup'; Case = 'an empty date'; Value = '{"type":"date","date":null,"function":"latest_date"}' }
        @{ Type = 'rollup'; Case = 'an array'; Value = '{"type":"array","array":[{"type":"number","number":8.5},{"type":"date","date":' + $day + '}],"function":"show_original"}' }
        @{ Type = 'rollup'; Case = 'an unsupported result'; Value = '{"type":"unsupported","unsupported":{},"function":"sum"}' }
        @{ Type = 'select'; Case = 'an option'; Value = $option }
        @{ Type = 'select'; Case = 'empty'; Value = 'null' }
        @{ Type = 'status'; Case = 'an option'; Value = $option }
        @{ Type = 'status'; Case = 'empty'; Value = 'null' }
        @{ Type = 'title'; Case = 'several pieces'; Value = "[$one,$two]" }
        @{ Type = 'title'; Case = 'empty'; Value = '[]' }
        @{ Type = 'unique_id'; Case = 'with a prefix'; Value = '{"number":42,"prefix":"TASK"}' }
        @{ Type = 'unique_id'; Case = 'without a prefix'; Value = '{"number":42,"prefix":null}' }
        @{ Type = 'url'; Case = 'an address'; Value = '"https://example.com/projects/launch"' }
        @{ Type = 'url'; Case = 'empty'; Value = 'null' }
        @{ Type = 'verification'; Case = 'verified'; Value = '{"state":"verified","date":{"start":"2026-09-01T09:00:00.000Z","end":"2026-10-01T09:00:00.000Z","time_zone":null},"verified_by":' + $user + '}' }
        @{ Type = 'verification'; Case = 'unverified'; Value = '{"state":"unverified","date":null,"verified_by":null}' }
        @{ Type = 'verification'; Case = 'expired'; Value = '{"state":"expired","date":{"start":"2026-09-01T09:00:00.000Z","end":"2026-10-01T09:00:00.000Z","time_zone":null},"verified_by":' + $user + '}' }
        @{ Type = 'verification'; Case = 'empty'; Value = 'null' }
    )
}

BeforeAll {
    function Get-Difference
    {
        # What of the expected JSON is missing or different in the actual one, as a list of paths.
        param ($Expected, $Actual, [string]$Path = '')

        if ($Expected -is [System.Collections.IDictionary])
        {
            if ($Actual -isnot [System.Collections.IDictionary]) { return "$Path is no object" }
            foreach ($key in $Expected.Keys)
            {
                if (-not $Actual.Contains($key)) { "$Path.$key is missing" }
                else { Get-Difference -Expected $Expected[$key] -Actual $Actual[$key] -Path "$Path.$key" }
            }
        }
        elseif ($Expected -is [array])
        {
            if ($Actual -isnot [array] -or $Actual.Count -ne $Expected.Count) { return "$Path has another number of items" }
            for ($i = 0; $i -lt $Expected.Count; $i++)
            {
                Get-Difference -Expected $Expected[$i] -Actual $Actual[$i] -Path "$Path[$i]"
            }
        }
        elseif ($null -eq $Expected -or $null -eq $Actual)
        {
            if ($null -ne $Expected -or $null -ne $Actual) { "$Path is <$Actual>, not <$Expected>" }
        }
        elseif ($Expected -is [datetime] -and $Actual -is [datetime])
        {
            if ($Expected.ToUniversalTime() -ne $Actual.ToUniversalTime()) { "$Path is another time" }
        }
        elseif ($Expected -cne $Actual) { "$Path is <$Actual>, not <$Expected>" }
    }
}

Describe 'Page property <Type>, <Case>' -ForEach $examples {
    BeforeAll {
        $json = "{`"id`":`"f%5C%3Ap`",`"type`":`"$Type`",`"$Type`":$Value}"
        $property = [PagePropertiesBase]::ConvertFromObject(($json | ConvertFrom-Json))
    }

    It 'is read into its class' {
        $property.GetType().Name | Should -Be "notion_$($Type)_page_property"
        $property.id | Should -Be 'f%5C%3Ap'
        $property.type | Should -Be $Type
    }

    It 'gives the same JSON again' {
        $actual = $property | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -AsHashtable
        Get-Difference -Expected ($json | ConvertFrom-Json -AsHashtable) -Actual $actual | Should -BeNullOrEmpty
    }
}

Describe 'Page properties' {
    It 'keeps a column named <_>' -ForEach 'Count', 'Keys', 'Values', 'SyncRoot', 'IsReadOnly' {
        $json = "{`"$_`":{`"id`":`"a`",`"type`":`"number`",`"number`":5},`"Other`":{`"id`":`"b`",`"type`":`"number`",`"number`":6}}"
        foreach ($value in ($json | ConvertFrom-Json), ($json | ConvertFrom-Json -AsHashtable))
        {
            $properties = [notion_pageproperties]::ConvertFromObject($value)
            $properties[$_].number | Should -Be 5
            $properties['Other'].number | Should -Be 6
        }
    }

    It 'gets a title for a new page' {
        $page = [notion_page]::new('Launch')
        $page.properties['title'].title[0].plain_text | Should -Be 'Launch'
    }

    It 'takes a value that was emptied by hand' {
        $property = [notion_email_page_property]::new('alex@example.com')
        $property.email = $null
        ($property | ConvertTo-Json | ConvertFrom-Json).email | Should -Be $null
        $null -eq $property.email | Should -BeTrue
    }

    It 'adds text to a <Type>' -ForEach @(@{ Type = 'title' }, @{ Type = 'rich_text' }) {
        $property = [PagePropertiesBase]::ConvertFromObject([pscustomobject]@{ id = 'a'; type = $Type; $Type = @() })
        $property.add('Launch')
        $property.$Type[0].text.content | Should -Be 'Launch'
    }

    It 'takes page ids for a relation' {
        $property = [notion_relation_page_property]::new(@('dd456007-6c66-4bba-957e-ea501dcda3a6'))
        $property.relation[0].id | Should -Be 'dd456007-6c66-4bba-957e-ea501dcda3a6'
        $property.has_more | Should -BeFalse
    }

    It 'gives a new multi-select option no invented id' {
        $null -eq [notion_multi_select_page_property]::new('red', 'High').multi_select[0].id | Should -BeTrue
    }
}

Describe 'The start of a date' {
    It 'is <Expected> for <Case>' -ForEach @(
        @{ Case = 'a day'; Value = '2026-09-15'; Expected = '2026-09-15' }
        @{ Case = 'a time in UTC'; Value = '2026-09-15T09:00:00.000Z'; Expected = '2026-09-15T09:00:00.000Z' }
        @{ Case = 'a time with an offset'; Value = '2026-09-15T09:00:00.000+02:00'; Expected = '2026-09-15T09:00:00.000+02:00' }
        @{ Case = '[datetime] in UTC'; Value = [datetime]::new(2026, 9, 15, 9, 0, 0, [DateTimeKind]::Utc); Expected = '2026-09-15T09:00:00.000Z' }
        @{ Case = '[DateTimeOffset]'; Value = [System.DateTimeOffset]::new(2026, 9, 15, 9, 0, 0, [timespan]::FromHours(-7)); Expected = '2026-09-15T09:00:00.000-07:00' }
        @{ Case = '[datetime] in a time zone'; Value = [datetime]::new(2026, 9, 15, 9, 0, 0); Zone = 'Europe/Vienna'; Expected = '2026-09-15T09:00:00.000' }
        @{ Case = 'a text in a time zone'; Value = '2026-09-15T09:00:00'; Zone = 'Europe/Vienna'; Expected = '2026-09-15T09:00:00' }
    ) {
        $date = [notion_date_page_property_structure]::new($Value, $null, $Zone)
        $date.start | Should -BeExactly $Expected
    }

    It 'is the local time for <Case> without a time zone' -ForEach @(
        @{ Case = '[datetime]'; Value = [datetime]::new(2026, 9, 15, 9, 0, 0) }
        @{ Case = 'a text'; Value = '2026-09-15T09:00:00' }
    ) {
        $local = [datetime]::new(2026, 9, 15, 9, 0, 0, [DateTimeKind]::Local).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ')
        [notion_date_page_property_structure]::new($Value, $null).start | Should -BeExactly $local
    }
}

Describe 'A date that is none' {
    It 'is refused: <Case>' -ForEach @(
        @{ Case = 'start'; Arguments = 'soon', $null }
        @{ Case = 'end'; Arguments = '2026-09-15', 'later' }
        @{ Case = 'start in a time zone'; Arguments = 'soon', $null, 'Europe/Vienna' }
        @{ Case = 'a day in a time zone'; Arguments = '2026-09-15', $null, 'Europe/Vienna' }
        @{ Case = 'an offset in a time zone'; Arguments = '2026-09-15T09:00:00+02:00', $null, 'Europe/Vienna' }
        @{ Case = '[DateTimeOffset] in a time zone'; Arguments = [System.DateTimeOffset]::new(2026, 9, 15, 9, 0, 0, [timespan]::Zero), $null, 'Europe/Vienna' }
        @{ Case = 'a day that does not exist'; Arguments = '2026-02-30', $null }
        @{ Case = 'a day in another notation'; Arguments = '09/15/2026', $null }
        @{ Case = 'a number'; Arguments = 5, $null }
        @{ Case = 'no start'; Arguments = $null, '2026-09-15' }
    ) {
        { [notion_date_page_property]::new.Invoke($Arguments) } | Should -Throw '*of the date is*'
    }
}

Describe 'A day' {
    It 'stays a day in <Zone>' -ForEach @(
        @{ Zone = 'Asia/Tokyo'; Manifest = $manifest }
        @{ Zone = 'America/New_York'; Manifest = $manifest }
    ) {
        # The time zone of a process is fixed, so this needs one of its own.
        $command = "Import-Module '$Manifest'; [notion_date_page_property]::new('2026-09-15', `$null).date.start"
        $before = $env:TZ
        try
        {
            $env:TZ = $Zone
            & (Get-Process -Id $PID).Path -NoProfile -Command $command | Should -Be '2026-09-15'
        }
        finally { $env:TZ = $before }
    }
}
