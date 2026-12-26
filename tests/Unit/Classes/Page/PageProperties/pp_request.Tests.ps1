BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
    $manifest = Join-Path -Path @(Get-Module -Name Notion)[0].ModuleBase -ChildPath 'Notion.psd1'

    # Value: as the API returns it, Request: what is sent back.
    # https://developers.notion.com/reference/page-property-values
    $option = '{"id":"ff8e9269-9579-47f7-8f6e-83a84716863c","name":"High","color":"red"}'
    $text = '{"type":"text","text":{"content":"Launch","link":null},"annotations":{"bold":true,"italic":false,"strikethrough":false,"underline":false,"code":false,"color":"default"},"plain_text":"Launch","href":null}'
    $sentText = '{"type":"text","text":{"content":"Launch"},"annotations":{"bold":true,"italic":false,"strikethrough":false,"underline":false,"code":false,"color":"default"}}'
    $requests = @(
        @{ Type = 'checkbox'; Value = 'true'; Request = 'true' }
        @{ Type = 'checkbox'; Value = 'false'; Request = 'false' }
        @{ Type = 'date'; Value = '{"start":"2026-09-15","end":null,"time_zone":null}'; Request = '{"start":"2026-09-15","end":null,"time_zone":null}' }
        @{ Type = 'date'; Value = 'null'; Request = 'null' }
        @{ Type = 'email'; Value = '"alex@example.com"'; Request = '"alex@example.com"' }
        @{ Type = 'email'; Value = 'null'; Request = 'null' }
        @{ Type = 'files'; Value = '[{"name":"Brief.pdf","type":"external","external":{"url":"https://example.com/brief.pdf"}}]'; Request = '[{"name":"Brief.pdf","type":"external","external":{"url":"https://example.com/brief.pdf"}}]' }
        @{ Type = 'files'; Value = '[]'; Request = '[]' }
        @{ Type = 'multi_select'; Value = "[$option]"; Request = '[{"name":"High"}]' }
        @{ Type = 'multi_select'; Value = '[]'; Request = '[]' }
        @{ Type = 'number'; Value = '3.7'; Request = '3.7' }
        @{ Type = 'number'; Value = '0'; Request = '0' }
        @{ Type = 'number'; Value = 'null'; Request = 'null' }
        @{ Type = 'people'; Value = '[{"object":"user","id":"u1","type":"person","name":"Alex","person":{"email":"alex@example.com"}},{"object":"group","id":"g1","name":"Team"}]'; Request = '[{"id":"u1"},{"id":"g1"}]' }
        @{ Type = 'people'; Value = '[]'; Request = '[]' }
        @{ Type = 'phone_number'; Value = '"+1 555 0100"'; Request = '"+1 555 0100"' }
        @{ Type = 'phone_number'; Value = 'null'; Request = 'null' }
        @{ Type = 'relation'; Value = '[{"id":"p1"}]'; Request = '[{"id":"p1"}]' }
        @{ Type = 'relation'; Value = '[]'; Request = '[]' }
        @{ Type = 'rich_text'; Value = "[$text]"; Request = "[$sentText]" }
        @{ Type = 'rich_text'; Value = '[]'; Request = '[]' }
        @{ Type = 'select'; Value = $option; Request = '{"name":"High"}' }
        @{ Type = 'select'; Value = 'null'; Request = 'null' }
        @{ Type = 'status'; Value = $option; Request = '{"name":"High"}' }
        @{ Type = 'status'; Value = 'null'; Request = 'null' }
        @{ Type = 'title'; Value = "[$text,$text]"; Request = "[$sentText,$sentText]" }
        @{ Type = 'title'; Value = '[]'; Request = '[]' }
        @{ Type = 'url'; Value = '"https://example.com"'; Request = '"https://example.com"' }
        @{ Type = 'url'; Value = 'null'; Request = 'null' }
        @{ Type = 'verification'; Value = '{"state":"unverified","date":null,"verified_by":null}'; Request = '{"state":"unverified"}' }
    )
    $knownTypes = [Enum]::GetNames([notion_page_property_type]) | Where-Object { $_ -ne 'unsupported' }
}

BeforeAll {
    function Read-Properties([string]$Json) { [notion_pageproperties]::ConvertFromObject(($Json | ConvertFrom-Json)) }

    # Sorted, so that two texts can be compared.
    function ConvertTo-SortedJson($Value)
    {
        function Sort-Key($Item)
        {
            if ($Item -is [System.Collections.IDictionary])
            {
                $sorted = [ordered]@{}
                foreach ($key in ($Item.Keys | Sort-Object)) { $sorted[$key] = Sort-Key $Item[$key] }
                return $sorted
            }
            if ($Item -is [array]) { return , @($Item | ForEach-Object { Sort-Key $_ }) }
            if ($Item -is [long]) { return [double]$Item }
            return $Item
        }
        Sort-Key ($Value | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -AsHashtable) | ConvertTo-Json -Depth 20 -Compress
    }
}

Describe 'A <Type> of <Value>' -ForEach $requests {
    It 'is sent as <Request>' {
        $properties = Read-Properties "{`"Column`":{`"id`":`"a`",`"type`":`"$Type`",`"$Type`":$Value}}"
        $expected = "{`"Column`":{`"$Type`":$Request}}" | ConvertFrom-Json -AsHashtable
        ConvertTo-SortedJson $properties.ToRequest() | Should -BeExactly (ConvertTo-SortedJson $expected)
        $properties.GetSkipped() | Should -BeNullOrEmpty
    }
}

Describe 'What cannot be sent' {
    It 'leaves out <Type>, which only Notion sets' -ForEach @(
        @{ Type = 'created_by'; Value = '{"object":"user","id":"u1"}' }
        @{ Type = 'created_time'; Value = '"2026-09-01T09:00:00.000Z"' }
        @{ Type = 'formula'; Value = '{"type":"number","number":16}' }
        @{ Type = 'last_edited_by'; Value = '{"object":"user","id":"u1"}' }
        @{ Type = 'last_edited_time'; Value = '"2026-09-04T14:30:00.000Z"' }
        @{ Type = 'rollup'; Value = '{"type":"number","number":8,"function":"sum"}' }
        @{ Type = 'unique_id'; Value = '{"number":42,"prefix":"TASK"}' }
    ) {
        $properties = Read-Properties "{`"Column`":{`"id`":`"a`",`"type`":`"$Type`",`"$Type`":$Value}}"
        $properties.ToRequest().Count | Should -Be 0
        $properties.GetSkipped() | Should -BeNullOrEmpty
    }

    It 'leaves out and names <Case>' -ForEach @(
        @{ Case = 'an unknown type'; Json = '{"id":"a","type":"new_type","new_type":{"value":5}}' }
        # The API returned only the first 25 pages; sending them would remove the others.
        @{ Case = 'an incomplete relation'; Json = '{"id":"a","type":"relation","relation":[{"id":"p1"}],"has_more":true}' }
        # Sending it would make this integration the one who verified the page.
        @{ Case = 'a verification by somebody'; Json = '{"id":"a","type":"verification","verification":{"state":"verified","date":null,"verified_by":{"object":"user","id":"u1"}}}' }
    ) {
        $properties = Read-Properties "{`"Bad`":$Json,`"Count`":{`"id`":`"b`",`"type`":`"number`",`"number`":null}}"
        $properties.ToRequest().Keys | Should -Be 'Count'
        $properties.GetSkipped() | Should -Be 'Bad'
    }
}

# https://developers.notion.com/reference/request-limits: Notion refuses the whole request.
Describe 'More than 100 entries in a <Type>' -ForEach @(
    @{ Type = 'relation'; Entry = @{ id = 'p1' } }
    @{ Type = 'people'; Entry = @{ object = 'user'; id = 'u1' } }
    @{ Type = 'multi_select'; Entry = @{ name = 'High' } }
    @{ Type = 'files'; Entry = @{ name = 'a.pdf'; type = 'external'; external = @{ url = 'https://example.com/a.pdf' } } }
    @{ Type = 'title'; Entry = @{ type = 'text'; text = @{ content = 'a' } } }
    @{ Type = 'rich_text'; Entry = @{ type = 'text'; text = @{ content = 'a' } } }
) {
    It 'are named and left out when they come from Notion' {
        $properties = [notion_pageproperties]::ConvertFromObject(@{ Long = @{ id = 'a'; type = $Type; $Type = @($Entry) * 101 } })
        $properties.GetSkipped() | Should -Be 'Long'
        $properties.ToRequest().get_Count() | Should -Be 0
    }

    It 'are refused when they come from the caller' {
        $properties = [notion_pageproperties]::ConvertFromObject(@{ Long = @{ type = $Type; $Type = @($Entry) * 101 } })
        { $properties.ToRequest() } | Should -Throw '*100*'
    }

    It 'are too many, 100 are not' {
        $properties = [notion_pageproperties]::ConvertFromObject(@{ Long = @{ type = $Type; $Type = @($Entry) * 100 } })
        $properties.ToRequest()['Long'][$Type].Count | Should -Be 100
    }
}

# https://developers.notion.com/reference/retrieve-a-page: a page has at most 25 people and mentions of a property.
Describe 'A list that Notion can have cut off' {
    BeforeAll {
        $user = @{ object = 'user'; id = 'u1' }
        $mention = @{ type = 'mention'; mention = @{ type = 'user'; user = $user }; plain_text = '@Alex' }
        $text = @{ type = 'text'; text = @{ content = 'a' }; plain_text = 'a' }
        function Read-Column($Type, $Entries)
        {
            [notion_pageproperties]::ConvertFromObject(@{ Column = @{ id = 'a'; type = $Type; $Type = @($Entries) } })
        }
    }

    It 'is not sent: 25 people' {
        $properties = Read-Column 'people' (@($user) * 25)
        $properties.GetSkipped() | Should -Be 'Column'
        $properties.ToRequest().get_Count() | Should -Be 0
    }

    It 'is not sent either after somebody was added' {
        $properties = Read-Column 'people' (@($user) * 25)
        $properties['Column'].people += [notion_user]::new('u2')
        $properties.GetSkipped() | Should -Be 'Column'
    }

    It 'is complete with 24 people' {
        $properties = Read-Column 'people' (@($user) * 24)
        $properties.GetSkipped() | Should -BeNullOrEmpty
        $properties.ToRequest()['Column'].people.Count | Should -Be 24
    }

    It 'is sent when the caller made it' {
        $properties = [notion_pageproperties]::ConvertFromObject(@{ Column = @{ people = @($user) * 30 } })
        $properties.ToRequest()['Column'].people.Count | Should -Be 30
        [notion_people_page_property]::new(@($user) * 30).CanWrite() | Should -BeTrue
    }

    It 'is not sent: a <_> with 25 mentions' -ForEach 'title', 'rich_text' {
        (Read-Column $_ ((@($mention) * 25) + $text)).GetSkipped() | Should -Be 'Column'
        (Read-Column $_ ((@($mention) * 24) + $text)).GetSkipped() | Should -BeNullOrEmpty
        (Read-Column $_ (@($text) * 30)).GetSkipped() | Should -BeNullOrEmpty
    }

    It 'does not show in the JSON' {
        $json = (Read-Column 'people' (@($user) * 25))['Column'] | ConvertTo-Json -Depth 5 | ConvertFrom-Json
        $json.PSObject.Properties.Name | Sort-Object | Should -Be 'id', 'people', 'type'
    }
}

# https://developers.notion.com/reference/post-page
Describe 'A property in the form of the Notion examples' {
    It 'sends a <Type> whose text has no type' -ForEach @{ Type = 'title' }, @{ Type = 'rich_text' } {
        $properties = [notion_pageproperties]::ConvertFromObject(@{ Name = @{ $Type = @(@{ text = @{ content = 'Tuscan kale' } }) } })

        $sent = $properties.ToRequest()['Name'].$Type[0]
        $sent.type | Should -Be 'text'
        $sent.text.content | Should -Be 'Tuscan kale'
    }
}

Describe 'Mentions in a title and a text' {
    BeforeAll {
        $annotations = @{ bold = $true; italic = $false; strikethrough = $false; underline = $false; code = $false; color = 'default' }
        function Read-Mention($Type, $Content)
        {
            @{ type = 'mention'; mention = @{ type = $Type; $Type = $Content }; annotations = $annotations; plain_text = 'shown'; href = 'https://example.com' }
        }
    }

    It 'sends only the id of a <Kind> in a <Type>' -ForEach @(
        foreach ($type in 'title', 'rich_text')
        {
            @{ Type = $type; Kind = 'user'; Content = @{ object = 'user'; id = 'x1'; type = 'person'; name = 'Alex'; avatar_url = $null; person = @{} } }
            @{ Type = $type; Kind = 'page'; Content = @{ id = 'x1' } }
            @{ Type = $type; Kind = 'custom_emoji'; Content = @{ id = 'x1'; name = 'bufo'; url = 'https://example.com/bufo.png' } }
        }
    ) {
        $property = [PagePropertiesBase]::ConvertFromObject(@{ id = 'a'; type = $Type; $Type = @(Read-Mention $Kind $Content) })

        $property.CanWrite() | Should -BeTrue
        $request = $property.ToRequest() | ConvertTo-Json -Depth 20 | ConvertFrom-Json -AsHashtable
        $request[$Type][0].Keys | Sort-Object | Should -Be 'annotations', 'mention', 'type'
        $request[$Type][0].mention.Keys | Sort-Object | Should -Be (@($Kind, 'type') | Sort-Object)
        $request[$Type][0].mention[$Kind].Keys | Should -Be 'id'
        $request[$Type][0].annotations.bold | Should -BeTrue
    }

    # Notion refuses the whole request, and as a text the mention would be lost
    It 'leaves out a <Type> with a <Kind> that was read, and names it' -ForEach @(
        foreach ($type in 'title', 'rich_text')
        {
            @{ Type = $type; Kind = 'link_preview'; Content = @{ url = 'https://example.com' } }
            @{ Type = $type; Kind = 'link_mention'; Content = @{ href = 'https://example.com'; title = 'Example' } }
            @{ Type = $type; Kind = 'brand_new'; Content = @{ answer = 42 } }
        }
    ) {
        $properties = [notion_pageproperties]::ConvertFromObject(@{ Column = @{ id = 'a'; type = $Type; $Type = @(Read-Mention $Kind $Content) } })

        $properties.GetSkipped() | Should -Be 'Column'
        $properties.ToRequest().get_Count() | Should -Be 0
    }

    It 'sends a <Kind> as its text and link when it is given as a title' -ForEach @(
        @{ Kind = 'link_preview'; Content = @{ url = 'https://example.com' } }
        @{ Kind = 'brand_new'; Content = @{ answer = 42 } }
    ) {
        $request = [notion_title_page_property]::new([rich_text]::ConvertFromObject((Read-Mention $Kind $Content))).ToRequest()

        $request.title[0].type | Should -Be 'text'
        $request.title[0].text.content | Should -Be 'shown'
        $request.title[0].text.link.url | Should -Be 'https://example.com'
    }
}

Describe 'A mention without its target' {
    It 'is not sent, and the property is named' {
        $property = [notion_rich_text_page_property]::new(@())
        $property.id = 'a'
        $piece = [rich_text_mention]::new()
        $piece.mention = [rich_text_mention_page]::new()
        $property.rich_text = @($piece)
        $property.CanWrite() | Should -BeFalse
    }
}

Describe 'Changed values' {
    It 'sends the new option when only the name is changed' {
        $properties = Read-Properties '{"State":{"id":"a","type":"select","select":{"id":"o1","name":"Open","color":"red"}}}'
        $properties['State'].select.name = 'Done'
        $properties.ToRequest()['State'].select.name | Should -Be 'Done'
        $properties.ToRequest()['State'].select.id | Should -BeNullOrEmpty
    }

    It 'sends a time that was set as [datetime]' {
        $property = [notion_date_page_property]::new('2026-09-15', $null)
        $property.date.start = [datetime]::new(2026, 9, 15, 9, 0, 0, [DateTimeKind]::Utc)
        $property.ToRequest().date.start | Should -BeExactly '2026-09-15T09:00:00.000Z'
    }

    It 'keeps the offset of a time as Notion sent it: <_>' -ForEach '2026-09-15T09:00:00.000+02:00', '2026-09-15T09:00:00.000-07:00', '2026-09-15T09:00:00.000+00:00' {
        $value = @{ id = 'a'; type = 'date'; date = @{ start = $_; end = $null; time_zone = $null } }
        $property = [PagePropertiesBase]::ConvertFromObject($value)
        $property.date.start | Should -BeExactly $_
        $property.ToRequest().date.start | Should -BeExactly $_
    }

    It 'takes a [DateTimeOffset] as the whole date' {
        $value = @{ date = [System.DateTimeOffset]::new(2026, 9, 15, 9, 0, 0, [timespan]::FromHours(2)) }
        [PagePropertiesBase]::ConvertFromObject($value).date.start | Should -BeExactly '2026-09-15T09:00:00.000+02:00'
    }

    It 'sends a new verification' {
        $property = [notion_verification_page_property]::new('verified', $null, @{ start = '2026-09-01T09:00:00Z'; end = '2026-10-01T09:00:00Z' })
        $request = $property.ToRequest().verification
        $request.state | Should -Be 'verified'
        $request.date.end | Should -Be '2026-10-01T09:00:00Z'
        $request.Contains('verified_by') | Should -BeFalse
    }

    It 'clears a text that was set to an empty string' {
        $null -eq [notion_url_page_property]::new('').ToRequest().url | Should -BeTrue
    }

    It 'sends a column named <_>' -ForEach 'Count', 'Keys' {
        $properties = Read-Properties "{`"$_`":{`"id`":`"a`",`"type`":`"number`",`"number`":5}}"
        $body = @{ properties = $properties.ToRequest() } | ConvertTo-Json -Depth 20 | ConvertFrom-Json -AsHashtable
        $body['properties'][$_]['number'] | Should -Be 5
    }

    It 'keeps columns apart whose names differ only in case' {
        $properties = [notion_pageproperties]::new()
        $properties.Add('Title', [notion_rich_text_page_property]::new(@()))
        $properties.Add('title', [notion_title_page_property]::new('Launch'))
        $request = $properties.ToRequest()
        $request.get_Count() | Should -Be 2
        $request['Title'].ContainsKey('rich_text') | Should -BeTrue
        $request['title'].ContainsKey('title') | Should -BeTrue
    }

    It 'refuses a <Type> without a name and an id, instead of clearing the value' -ForEach @(
        @{ Type = 'select'; Value = @{ color = 'red' } }
        @{ Type = 'status'; Value = @{ color = 'red' } }
        @{ Type = 'multi_select'; Value = @(@{ color = 'red' }) }
    ) {
        $properties = [notion_pageproperties]::ConvertFromObject(@{ State = @{ $Type = $Value } })
        { $properties.ToRequest() } | Should -Throw '*name*'
    }

    It 'takes a value without a class' {
        $properties = [notion_pageproperties]::new()
        $properties['Amount'] = @{ type = 'number'; number = 5 }
        $properties.ToRequest()['Amount'].number | Should -Be 5
    }
}

Describe 'Finding the class' {
    It 'finds the class of <_> by its name' -ForEach $knownTypes {
        "notion_$($_)_page_property" -as [type] | Should -Not -BeNullOrEmpty
        [PagePropertiesBase]::GetPropertyClass($_).Name | Should -Be "notion_$($_)_page_property"
    }

    It 'works in a new session outside of the module' -ForEach @(@{ Manifest = $manifest }) {
        $command = "Import-Module '$Manifest'; `$value = [pscustomobject]@{ id = 'a'; type = 'number'; number = 5 }; (@{ object = 'page'; id = 'p'; properties = @{ A = `$value }; parent = @{ type = 'workspace' } } | ConvertTo-NotionObject).properties['A'].GetType().Name"
        & (Get-Process -Id $PID).Path -NoProfile -Command $command | Should -Be 'notion_number_page_property'
    }

    It 'keeps the unknown type <Type> with id, name and raw data' -ForEach @(@{ Type = 'new_type' }, @{ Type = 'Number]' }) {
        $value = [pscustomobject]@{ id = 'a'; type = $Type; $Type = @{ value = 5 } }
        $property = [PagePropertiesBase]::ConvertFromObject($value)
        $property | Should -BeOfType [notion_unsupported_page_property]
        $property.type | Should -Be 'unsupported'
        $property.original_type | Should -Be $Type
        $property.id | Should -Be 'a'
        [object]::ReferenceEquals($property.raw, $value) | Should -BeTrue
    }

    It 'keeps the page when one value cannot be read' {
        $properties = Read-Properties '{"Bad":{"id":"a","type":"select","select":{"id":"o","name":"X","color":"no_color"}},"Good":{"id":"b","type":"number","number":1}}'
        $properties['Good'].number | Should -Be 1
        $properties['Bad'] | Should -BeOfType [notion_unsupported_page_property]
        $properties['Bad'].original_type | Should -Be 'select'
        $properties['Bad'].raw.select.name | Should -Be 'X'
    }

    It 'takes a <Type> without the type, as in the examples of Notion' -ForEach @(
        @{ Type = 'number'; Value = 5; Path = { $_.number }; Expected = 5 }
        @{ Type = 'select'; Value = @{ name = 'High' }; Path = { $_.select.name }; Expected = 'High' }
        @{ Type = 'date'; Value = @{ start = '2026-09-15' }; Path = { $_.date.start }; Expected = '2026-09-15' }
        @{ Type = 'number'; Value = $null; Path = { $null -eq $_.number }; Expected = $true }
    ) {
        foreach ($given in @{ $Type = $Value }, [pscustomobject]@{ $Type = $Value })
        {
            $property = [PagePropertiesBase]::ConvertFromObject($given)
            $property.type | Should -Be $Type
            $property | ForEach-Object $Path | Should -Be $Expected
        }
        $hashtable = @{ $Type = $Value }
        $null = [PagePropertiesBase]::ConvertFromObject($hashtable)
        $hashtable.Keys | Should -Be $Type
    }

    It 'takes the type of the caller in any case' {
        [PagePropertiesBase]::ConvertFromObject(@{ type = 'Number'; number = 5 }).type | Should -BeExactly 'number'
    }

    It 'refuses <Case>' -ForEach @(
        @{ Case = 'an unknown type of the caller'; Value = @{ type = 'numbr'; numbr = 5 } }
        @{ Case = 'two values without a type'; Value = @{ number = 5; checkbox = $true } }
        @{ Case = 'an unsupported one without a type'; Value = @{ unsupported = 5 } }
        @{ Case = 'a wrong value of the caller'; Value = @{ type = 'number'; number = 'many' } }
        @{ Case = 'a value without a type'; Value = @{ amount = 5 } }
        @{ Case = 'no value'; Value = $null }
    ) {
        { [notion_pageproperties]::ConvertFromObject(@{ Column = $Value }) } | Should -Throw
    }

    It 'takes a property that is one already' {
        $number = [notion_number_page_property]::new(4)
        $properties = [notion_pageproperties]::ConvertFromObject(@{ Amount = $number })
        [object]::ReferenceEquals($properties['Amount'], $number) | Should -BeTrue
    }
}
