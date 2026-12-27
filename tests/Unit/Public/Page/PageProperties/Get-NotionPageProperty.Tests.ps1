BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

# The answers are those of https://developers.notion.com/reference/property-item-object
Describe 'Get-NotionPageProperty' {
    BeforeAll {
        Start-NotionTestServer

        function Add-Answer([string]$PropertyItem, [string]$Results = '', [string]$NextCursor)
        {
            $next = $NextCursor ? "`"$NextCursor`"" : 'null'
            $more = $NextCursor ? 'true' : 'false'
            Add-NotionTestResponse -Body "{`"object`":`"list`",`"results`":[$Results],`"next_cursor`":$next,`"has_more`":$more,`"type`":`"property_item`",`"property_item`":$PropertyItem}"
        }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'reads a single value and passes the id on as it is' {
        Add-NotionTestResponse -Body '{"object":"property_item","id":"f%5C%3Ap","type":"number","number":3.7}'

        $property = Get-NotionPageProperty -PageId 'p1' -PropertyId 'f%5C%3Ap'

        $property | Should -BeOfType [notion_number_page_property]
        $property.number | Should -Be 3.7
        (Get-NotionTestRequest).Method | Should -Be 'GET'
        (Get-NotionTestRequest).Path | Should -Be '/v1/pages/p1/properties/f%5C%3Ap'
    }

    It 'puts the pieces of a <Type> together, over several answers' -ForEach @(@{ Type = 'title' }, @{ Type = 'rich_text' }) {
        $piece = '{{"object":"property_item","type":"{0}","id":"a","{0}":{{"type":"text","text":{{"content":"{1}","link":null}},"plain_text":"{1}","href":null}}}}'
        Add-Answer "{`"id`":`"a`",`"type`":`"$Type`",`"$Type`":{},`"next_url`":`"x`"}" ($piece -f $Type, 'One ') 'c2'
        Add-Answer "{`"id`":`"a`",`"type`":`"$Type`",`"$Type`":{},`"next_url`":null}" ($piece -f $Type, 'two')

        $property = Get-NotionPageProperty -PageId 'p1' -PropertyId 'a'

        @($property).Count | Should -Be 1
        $property.GetType().Name | Should -Be "notion_$($Type)_page_property"
        $property.id | Should -Be 'a'
        $property.$Type.plain_text -join '' | Should -Be 'One two'
        @(Get-NotionTestRequest)[1].Query | Should -Match 'start_cursor=c2'
    }

    It 'reads all pages of a relation, so that it can be sent' {
        Add-Answer '{"id":"a","type":"relation","relation":{},"next_url":"x"}' '{"object":"property_item","type":"relation","id":"a","relation":{"id":"r1"}}' 'c2'
        Add-Answer '{"id":"a","type":"relation","relation":{},"next_url":null}' '{"object":"property_item","type":"relation","id":"a","relation":{"id":"r2"}}'

        $property = Get-NotionPageProperty -PageId 'p1' -PropertyId 'a'

        $property.relation.id | Should -Be 'r1', 'r2'
        $property.has_more | Should -BeFalse
        $property.CanWrite() | Should -BeTrue
    }

    It 'reads people' {
        Add-Answer '{"id":"a","type":"people","people":{},"next_url":null}' '{"object":"property_item","type":"people","id":"a","people":{"object":"user","id":"u1"}}'

        (Get-NotionPageProperty -PageId 'p1' -PropertyId 'a').people.id | Should -Be 'u1'
    }

    It 'returns 30 people that can be sent, a page answer has only 25 of them' {
        $person = '{"object":"property_item","type":"people","id":"a","people":{"object":"user","id":"u1"}}'
        Add-Answer '{"id":"a","type":"people","people":{},"next_url":null}' ((@($person) * 30) -join ',')

        $property = Get-NotionPageProperty -PageId 'p1' -PropertyId 'a'

        $property.people.Count | Should -Be 30
        $property.CanWrite() | Should -BeTrue
    }

    It 'returns an empty <Type> as an empty property' -ForEach @(@{ Type = 'title' }, @{ Type = 'people' }, @{ Type = 'relation' }) {
        Add-Answer "{`"id`":`"a`",`"type`":`"$Type`",`"$Type`":{},`"next_url`":null}"

        $property = Get-NotionPageProperty -PageId 'p1' -PropertyId 'a'

        $property.GetType().Name | Should -Be "notion_$($Type)_page_property"
        $property.$Type.Count | Should -Be 0
    }

    It 'takes the result of a rollup from the last answer' {
        $related = '{"object":"property_item","id":"proj","type":"relation","relation":{"id":"r1"}}'
        Add-Answer '{"id":"roll","type":"rollup","rollup":{"type":"incomplete","incomplete":{},"function":"sum"},"next_url":"x"}' $related 'c2'
        Add-Answer '{"id":"roll","type":"rollup","rollup":{"type":"number","number":13.5,"function":"sum"},"next_url":null}' $related

        $property = Get-NotionPageProperty -PageId 'p1' -PropertyId 'roll'

        $property | Should -BeOfType [notion_rollup_page_property]
        $property.id | Should -Be 'roll'
        $property.rollup.number | Should -Be 13.5
    }

    It 'takes the values of a rollup that shows the original from the results' {
        Add-Answer '{"id":"roll","type":"rollup","rollup":{"type":"array","array":[],"function":"show_original"},"next_url":null}' '{"object":"property_item","id":"n","type":"number","number":8},{"object":"property_item","id":"n","type":"number","number":5}'

        (Get-NotionPageProperty -PageId 'p1' -PropertyId 'roll').rollup.array.number | Should -Be 8, 5
    }

    It 'keeps the values of a rollup Notion does not calculate, and says so' {
        Add-Answer '{"id":"roll","type":"rollup","rollup":{"type":"unsupported","unsupported":{},"function":"show_unique"},"next_url":null}' '{"object":"property_item","id":"n","type":"number","number":8},{"object":"property_item","id":"n","type":"number","number":5}'

        $property = Get-NotionPageProperty -PageId 'p1' -PropertyId 'roll' -WarningVariable warnings 3>$null

        $property.rollup.type | Should -Be 'unsupported'
        $property.rollup.function | Should -Be 'show_unique'
        $property.rollup.array.number | Should -Be 8, 5
        $warnings | Should -Match 'show_unique'
    }

    It 'asks for <Expected> when the property is <Given>' -ForEach @(
        @{ Given = 'Done?'; Expected = 'Done%3F' }
        @{ Given = 'C#'; Expected = 'C%23' }
        @{ Given = 'In/Out'; Expected = 'In%2FOut' }
        @{ Given = '100%'; Expected = '100%25' }
        @{ Given = 'f%5C%3Ap'; Expected = 'f%5C%3Ap' }
    ) {
        InModuleScope Notion -Parameters @{ Given = $Given; Expected = $Expected } {
            Mock Invoke-NotionApiCall { @{ object = 'property_item'; id = 'a'; type = 'number'; number = 1 } }
            $null = Get-NotionPageProperty -PageId 'p1' -PropertyId $Given
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Uri -ceq "/pages/p1/properties/$Expected" }
        }
    }

    It 'takes page ids from the pipeline' {
        Add-NotionTestResponse -Body '{"object":"property_item","id":"a","type":"number","number":1}'
        Add-NotionTestResponse -Body '{"object":"property_item","id":"a","type":"number","number":2}'

        ('p1', 'p2' | Get-NotionPageProperty -PropertyId 'a').number | Should -Be 1, 2
    }

    It 'keeps the whole answer when the value cannot be read' {
        Add-Answer '{"id":"roll","type":"rollup","rollup":{"type":"array","array":[],"function":"new_function"},"next_url":null}' '{"object":"property_item","id":"n","type":"number","number":8}'

        $property = Get-NotionPageProperty -PageId 'p1' -PropertyId 'roll'

        $property | Should -BeOfType [notion_unsupported_page_property]
        $property.raw.object | Should -Be 'list'
        $property.raw.results[0].number | Should -Be 8
    }

    It 'takes pages and property ids from the pipeline' {
        Add-NotionTestResponse -Body '{"object":"property_item","id":"a","type":"number","number":1}'
        Add-NotionTestResponse -Body '{"object":"property_item","id":"a","type":"number","number":2}'

        $pages = [pscustomobject]@{ id = 'p1' }, [pscustomobject]@{ id = 'p2' }
        ($pages | Get-NotionPageProperty -PropertyId 'a').number | Should -Be 1, 2
        (Get-NotionTestRequest).Path | Should -Be '/v1/pages/p1/properties/a', '/v1/pages/p2/properties/a'
    }

    It 'returns nothing after an error of the API' {
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find page'

        Get-NotionPageProperty -PageId 'p1' -PropertyId 'a' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}
