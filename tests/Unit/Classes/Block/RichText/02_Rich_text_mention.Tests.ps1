Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop
}

Describe "rich_text_mention" {
    BeforeAll {
        # Examples from https://developers.notion.com/reference/rich-text#mention
        function New-ApiMention
        {
            param ([string] $Type, [string] $Content, [string] $PlainText = "text", [string] $Href = "null")

            return @"
{
    "type": "mention",
    "mention": { "type": "$Type", "$Type": $Content },
    "annotations": { "bold": false, "italic": true, "strikethrough": false, "underline": false, "code": false, "color": "default" },
    "plain_text": "$PlainText",
    "href": $Href
}
"@ | ConvertFrom-Json -Depth 20
        }
    }

    Context "Reading" {
        It "Should keep the target of a <Type> mention in the round trip from JSON to class to JSON" -ForEach @(
            @{ Type = "database"; Class = "rich_text_mention_database"; Content = '{"id":"a1d8501e-1ac1-43e9-a6bd-ea9fe6c8822b"}'; Field = "id"; Expected = "a1d8501e-1ac1-43e9-a6bd-ea9fe6c8822b" }
            @{ Type = "page"; Class = "rich_text_mention_page"; Content = '{"id":"3c612f56-fdd0-4a30-a4d6-bda7d7426309"}'; Field = "id"; Expected = "3c612f56-fdd0-4a30-a4d6-bda7d7426309" }
            @{ Type = "user"; Class = "rich_text_mention_user"; Content = '{"object":"user","id":"b2e19928-b427-4aad-9a9d-fde65479b1d9"}'; Field = "id"; Expected = "b2e19928-b427-4aad-9a9d-fde65479b1d9" }
            @{ Type = "link_preview"; Class = "rich_text_mention_link_preview"; Content = '{"url":"https://workspace.slack.com/archives/C04PF0F9QSD"}'; Field = "url"; Expected = "https://workspace.slack.com/archives/C04PF0F9QSD" }
            @{ Type = "date"; Class = "rich_text_mention_date"; Content = '{"start":"2022-12-16","end":null}'; Field = "start"; Expected = "2022-12-16" }
            @{ Type = "template_mention"; Class = "rich_text_mention_template_mention"; Content = '{"type":"template_mention_date","template_mention_date":"today"}'; Field = "template_mention_date"; Expected = "today" }
            @{ Type = "template_mention"; Class = "rich_text_mention_template_mention"; Content = '{"type":"template_mention_user","template_mention_user":"me"}'; Field = "template_mention_user"; Expected = "me" }
            @{ Type = "custom_emoji"; Class = "rich_text_mention_custom_emoji"; Content = '{"id":"45ce454c-d427-4f53-9489-e5d0f3d1db6b","name":"bufo","url":"https://example.com/bufo.png"}'; Field = "id"; Expected = "45ce454c-d427-4f53-9489-e5d0f3d1db6b" }
            @{ Type = "link_mention"; Class = "rich_text_mention_link_mention"; Content = '{"href":"https://example.com","title":"Example"}'; Field = "title"; Expected = "Example" }
        ) {
            $text = [rich_text]::ConvertFromObject((New-ApiMention -Type $Type -Content $Content -PlainText "shown" -Href '"https://app.notion.com/p/1"'))

            $text | Should -BeOfType "rich_text_mention"
            $text.type | Should -Be "mention"
            $text.mention.GetType().Name | Should -Be $Class
            $text.mention.type | Should -Be $Type
            $text.plain_text | Should -Be "shown"
            $text.href | Should -Be "https://app.notion.com/p/1"
            $text.annotations.italic | Should -BeTrue

            $result = $text | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -Depth 20
            $result.type | Should -Be "mention"
            $result.mention.type | Should -Be $Type
            $result.mention.$Type.$Field | Should -BeExactly $Expected
        }

        It "Should keep an unknown mention type with its raw data" {
            $text = [rich_text]::ConvertFromObject((New-ApiMention -Type "brand_new" -Content '{"answer":42}' -PlainText "shown"))

            $text.mention | Should -BeOfType "rich_text_mention_unsupported"
            $text.mention.original_type | Should -Be "brand_new"
            $text.mention.raw.brand_new.answer | Should -Be 42
            $text.plain_text | Should -Be "shown"
        }
    }

    Context "Date mention" {
        It "Should leave a missing end empty" {
            $text = [rich_text]::ConvertFromObject((New-ApiMention -Type "date" -Content '{"start":"2022-12-16","end":null,"time_zone":null}'))

            $text.mention.date.end | Should -Be $null
            $text.mention.date.time_zone | Should -Be $null
        }

        It "Should keep start, end and time zone" {
            $text = [rich_text]::ConvertFromObject((New-ApiMention -Type "date" -Content '{"start":"2022-12-16T09:00:00","end":"2022-12-16T10:00:00","time_zone":"Europe/Vienna"}'))

            $text.mention.date.start | Should -Match "^2022-12-16T09:00:00"
            $text.mention.date.end | Should -Match "^2022-12-16T10:00:00"
            $text.mention.date.time_zone | Should -BeExactly "Europe/Vienna"
        }

        It "Should keep the moment of a date with time" {
            $text = [rich_text]::ConvertFromObject((New-ApiMention -Type "date" -Content '{"start":"2022-12-16T10:30:00.000+01:00","end":null}'))

            ([datetimeoffset]$text.mention.date.start).UtcDateTime | Should -Be ([datetime]::new(2022, 12, 16, 9, 30, 0, [DateTimeKind]::Utc))
        }

        It "Should use the same class as a date property" {
            [rich_text_mention_date]::new("2026-01-02").date | Should -BeOfType "notion_date_page_property_structure"
        }

        It "Should create a day from text and a moment from a date" {
            [rich_text_mention_date]::new("2026-01-02").date.start | Should -BeExactly "2026-01-02"
            [rich_text_mention_date]::new([datetime]::new(2026, 1, 2, 0, 0, 0, [DateTimeKind]::Utc)).date.start | Should -BeExactly "2026-01-02T00:00:00.000Z"
        }

        It "Should send no offset together with a time zone" {
            $start = [datetime]::new(2026, 1, 2, 3, 4, 5, [DateTimeKind]::Utc)

            $request = [rich_text_mention]::new([rich_text_mention_date]::new($start, $null, "Europe/Vienna")).ToRequest()

            $request.mention.date.start | Should -BeExactly "2026-01-02T03:04:05.000"
            $request.mention.date.time_zone | Should -Be "Europe/Vienna"
        }

        It "Should throw for text that is no date" {
            { [rich_text_mention_date]::new("tomorrow") } | Should -Throw "*tomorrow*"
        }
    }

    Context "Creating" {
        It "Should create a mention from a target" {
            $text = [rich_text_mention]::new([rich_text_mention_page]::new("3c612f56-fdd0-4a30-a4d6-bda7d7426309"))

            $text.type | Should -Be "mention"
            $text.mention.page.id | Should -Be "3c612f56-fdd0-4a30-a4d6-bda7d7426309"
        }

        It "Should create a mention through the factory method" {
            $text = [rich_text]::Create("mention", @{ bold = $true }, [rich_text_mention_database]::new("a1d8501e-1ac1-43e9-a6bd-ea9fe6c8822b"), $null)

            $text | Should -BeOfType "rich_text_mention"
            $text.mention.database.id | Should -Be "a1d8501e-1ac1-43e9-a6bd-ea9fe6c8822b"
            $text.annotations.bold | Should -BeTrue
        }

        It "Should create a template mention from <_>" -ForEach @("today", "now", "me") {
            $mention = [rich_text_mention_template_mention]::new($_)

            $mention.template_mention."$($mention.template_mention.type)" | Should -BeExactly $_
        }

        It "Should throw for a template mention the API does not know" {
            { [rich_text_mention_template_mention]::new("yesterday") } | Should -Throw "*yesterday*"
        }
    }

    Context "ToRequest" {
        It "Should send only what the API accepts for a <Type> mention" -ForEach @(
            @{ Type = "database"; Content = '{"id":"1"}'; Expected = '{"id":"1"}' }
            @{ Type = "page"; Content = '{"id":"1"}'; Expected = '{"id":"1"}' }
            @{ Type = "user"; Content = '{"object":"user","id":"1","type":"person","name":"A","avatar_url":null}'; Expected = '{"id":"1"}' }
            @{ Type = "custom_emoji"; Content = '{"id":"1","name":"bufo","url":"https://example.com/bufo.png"}'; Expected = '{"id":"1"}' }
            @{ Type = "date"; Content = '{"start":"2022-12-16","end":null,"time_zone":null}'; Expected = '{"start":"2022-12-16"}' }
            @{ Type = "date"; Content = '{"start":"2022-12-16","end":"2022-12-18"}'; Expected = '{"start":"2022-12-16","end":"2022-12-18"}' }
            @{ Type = "template_mention"; Content = '{"type":"template_mention_date","template_mention_date":"now"}'; Expected = '{"type":"template_mention_date","template_mention_date":"now"}' }
            @{ Type = "template_mention"; Content = '{"type":"template_mention_user","template_mention_user":"me"}'; Expected = '{"type":"template_mention_user","template_mention_user":"me"}' }
        ) {
            $request = [rich_text]::ConvertFromObject((New-ApiMention -Type $Type -Content $Content)).ToRequest()

            $request.PSObject.Properties.Name | Should -Be @("type", "mention", "annotations")
            $request.mention | ConvertTo-Json -Depth 20 -Compress | Should -BeExactly "{`"type`":`"$Type`",`"$Type`":$Expected}"
        }

        It "Should send a <Type> mention, which the API does not accept, as text with its link" -ForEach @(
            @{ Type = "link_preview"; Content = '{"url":"https://example.com"}' }
            @{ Type = "link_mention"; Content = '{"href":"https://example.com","title":"Example"}' }
            @{ Type = "brand_new"; Content = '{"answer":42}' }
        ) {
            $request = [rich_text]::ConvertFromObject((New-ApiMention -Type $Type -Content $Content -PlainText "shown" -Href '"https://example.com"')).ToRequest()

            $request.type | Should -Be "text"
            $request.text | ConvertTo-Json -Compress | Should -BeExactly '{"content":"shown","link":{"url":"https://example.com"}}'
            $request.annotations.italic | Should -BeTrue
        }

        It "Should send the address of a link preview that was created with new()" {
            $request = [rich_text_mention]::new([rich_text_mention_link_preview]::new("https://example.com")).ToRequest()

            $request | ConvertTo-Json -Depth 5 -Compress | Should -BeExactly '{"type":"text","text":{"content":"https://example.com","link":{"url":"https://example.com"}}}'
        }

        It "Should be used by blocks, so that an unknown mention does not stop the request" {
            $mention = New-ApiMention -Type "brand_new" -Content '{"answer":42}' -PlainText "shown"
            $block = [notion_paragraph_block]::new($mention)
            $code = [notion_code_block]::new("x", $mention, "json")
            $row = [notion_table_row_block]::new(@([rich_text]::ConvertFromObject($mention), "b"))

            $block.ToRequest().paragraph.rich_text[0].text.content | Should -Be "shown"
            $code.ToRequest().code.caption[0].text.content | Should -Be "shown"
            $row.ToRequest().table_row.cells[0][0].text.content | Should -Be "shown"
            @($block, $code, $row).ForEach({ $_.ToRequest() }) | ConvertTo-Json -Depth 20 | Should -Not -Match "raw|plain_text|href"
        }
    }

    Context "In a block" {
        It "Should not make a block with a date mention unreadable" {
            $value = [PSCustomObject]@{ type = "paragraph"; paragraph = [PSCustomObject]@{ rich_text = @((New-ApiMention -Type "date" -Content '{"start":"2022-12-16","end":null}')) } }

            $block = [notion_paragraph_block]::ConvertFromObject($value)

            $block.paragraph.rich_text[0].mention.date.start | Should -Be "2022-12-16"
        }
    }
}
