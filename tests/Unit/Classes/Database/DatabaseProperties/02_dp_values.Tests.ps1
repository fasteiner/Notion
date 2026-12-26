BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule

    # Types without a configuration
    $emptyTypes = 'checkbox', 'created_by', 'created_time', 'date', 'email', 'files', 'last_edited_by', 'last_edited_time',
    'people', 'phone_number', 'rich_text', 'title', 'url'

    # Value: as the API returns it (https://developers.notion.com/reference/property-object), Request: what is sent back.
    $option = '{"id":"o1","name":"High","color":"red","description":null}'
    $sent = '{"id":"o1","name":"High","color":"red"}'
    $configured = @(
        @{ Type = 'formula'; Value = '{"expression":"prop(\"Estimate\") * 2"}'; Request = '{"expression":"prop(\"Estimate\") * 2"}' }
        @{ Type = 'multi_select'; Value = "{`"options`":[$option]}"; Request = "{`"options`":[$sent]}" }
        @{ Type = 'multi_select'; Value = '{"options":[]}'; Request = '{"options":[]}' }
        @{ Type = 'number'; Value = '{"format":"euro"}'; Request = '{"format":"euro"}' }
        @{ Type = 'relation'; Value = '{"database_id":"d1","type":"single_property","single_property":{}}'; Request = '{"database_id":"d1","type":"single_property","single_property":{}}' }
        @{ Type = 'relation'; Value = '{"database_id":"d1","type":"dual_property","dual_property":{"synced_property_name":"Tasks","synced_property_id":"JU]K"}}'; Request = '{"database_id":"d1","type":"dual_property","dual_property":{"synced_property_name":"Tasks","synced_property_id":"JU]K"}}' }
        @{ Type = 'rollup'; Value = '{"relation_property_id":"proj","relation_property_name":"Projects","rollup_property_id":"estM","rollup_property_name":"Estimate","function":"sum"}'; Request = '{"relation_property_name":"Projects","rollup_property_name":"Estimate","function":"sum"}' }
        @{ Type = 'select'; Value = "{`"options`":[$option]}"; Request = "{`"options`":[$sent]}" }
        @{ Type = 'select'; Value = '{"options":[]}'; Request = '{"options":[]}' }
        @{ Type = 'status'; Value = "{`"options`":[$option],`"groups`":[{`"id`":`"g1`",`"name`":`"To-do`",`"color`":`"gray`",`"option_ids`":[`"o1`"]}]}"; Request = "{`"options`":[$($sent -replace '}$', ',"group":"To-do"}')]}" }
        @{ Type = 'unique_id'; Value = '{"prefix":"TASK"}'; Request = '{"prefix":"TASK"}' }
        @{ Type = 'unique_id'; Value = '{"prefix":null}'; Request = '{"prefix":null}' }
    ) + $emptyTypes.ForEach({ @{ Type = $_; Value = '{}'; Request = '{}' } })
    $knownTypes = [Enum]::GetNames([notion_database_property_type]) | Where-Object { $_ -ne 'unsupported' }
}

BeforeAll {
    function Read-Properties([string]$Json) { [notion_databaseproperties]::ConvertFromObject(($Json | ConvertFrom-Json)) }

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
            return $Item
        }
        Sort-Key ($Value | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -AsHashtable) | ConvertTo-Json -Depth 20 -Compress
    }
}

Describe 'Database property <Type> with <Value>' -ForEach $configured {
    BeforeAll {
        $properties = Read-Properties "{`"Column`":{`"id`":`"a`",`"name`":`"Column`",`"description`":null,`"type`":`"$Type`",`"$Type`":$Value}}"
    }

    It 'is read into its class' {
        $property = $properties['Column']
        $property.GetType().Name | Should -Be "notion_$($Type)_database_property"
        $property.id | Should -Be 'a'
        $property.name | Should -Be 'Column'
        $property.type | Should -Be $Type
    }

    It 'is sent as <Request>' {
        $expected = "{`"Column`":{`"$Type`":$Request}}" | ConvertFrom-Json -AsHashtable
        ConvertTo-SortedJson $properties.ToRequest() | Should -BeExactly (ConvertTo-SortedJson $expected)
        $properties.GetSkipped() | Should -BeNullOrEmpty
    }
}

Describe 'Database property <_>, new' -ForEach $emptyTypes {
    It 'has an empty configuration' {
        $property = "notion_$($_)_database_property" -as [type] | ForEach-Object { $_::new() }
        $property.type | Should -Be $_
        $property.$_ | Should -BeOfType [hashtable]
        $property.$_.Count | Should -Be 0
        (ConvertTo-Json $property.ToRequest() -Compress) | Should -Be "{`"$_`":{}}"
    }
}

Describe 'Database properties in a request' {
    It 'never sends an unknown column as null, that would delete it' {
        $properties = Read-Properties '{"New":{"id":"a","name":"New","type":"new_type","new_type":{"value":5}},"Count":{"id":"b","name":"Count","type":"date","date":{}}}'
        $properties['New'] | Should -BeOfType [notion_unsupported_database_property]
        $properties['New'].type | Should -Be 'unsupported'
        $properties['New'].original_type | Should -Be 'new_type'
        $properties['New'].name | Should -Be 'New'
        $properties['New'].raw.new_type.value | Should -Be 5
        $properties.ToRequest().Keys | Should -Be 'Count'
        $properties.GetSkipped() | Should -Be 'New'
        $properties.GetRemovals() | Should -BeNullOrEmpty
    }

    It 'keeps the database when one column cannot be read' {
        $properties = Read-Properties '{"Bad":{"id":"a","name":"Bad","type":"number","number":{"format":"new_currency"}},"Good":{"id":"b","name":"Good","type":"date","date":{}}}'
        $properties['Good'].type | Should -Be 'date'
        $properties['Bad'].original_type | Should -Be 'number'
        $properties.GetSkipped() | Should -Be 'Bad'
    }

    It 'sends null only for a column that was marked' {
        $properties = Read-Properties '{"Old":{"id":"a","name":"Old","type":"date","date":{}}}'
        $properties.MarkForRemoval('Old')
        $request = $properties.ToRequest()
        $request.ContainsKey('Old') | Should -BeTrue
        $request['Old'] | Should -BeNullOrEmpty
    }

    It 'renames a column' {
        $properties = Read-Properties '{"Old":{"id":"a","name":"Old","type":"date","date":{}}}'
        $properties['Old'].name = 'New'
        $properties.ToRequest()['Old'].name | Should -Be 'New'
    }

    It 'leaves out the id of a new option' {
        $property = [notion_select_database_property]::new('red', 'High')
        $property.ToRequest().select.options[0].ContainsKey('id') | Should -BeFalse
        $property.ToRequest().select.options[0].name | Should -Be 'High'
    }

    It 'refuses <Case>' -ForEach @(
        @{ Case = 'a wrong format'; Value = @{ type = 'number'; number = @{ format = 'shells' } } }
        @{ Case = 'a number without a configuration'; Value = @{ type = 'number' } }
        @{ Case = 'a formula without a configuration'; Value = @{ type = 'formula' } }
        @{ Case = 'a formula without an expression'; Value = @{ type = 'formula'; formula = @{ text = 'x' } } }
        @{ Case = 'a relation without a type'; Value = @{ type = 'relation'; relation = @{ database_id = 'd1' } } }
        @{ Case = 'a relation of another type'; Value = @{ type = 'relation'; relation = @{ type = 'triple_property' } } }
        @{ Case = 'a property without a type'; Value = @{ name = 'Column' } }
    ) {
        { [notion_databaseproperties]::ConvertFromObject(@{ Column = $Value }) } | Should -Throw
    }

    It 'refuses to add <Case>' -ForEach @(@{ Case = 'nothing'; Value = $null }, @{ Case = 'a text'; Value = 'date' }) {
        { [notion_databaseproperties]::new().Add('Column', $Value) } | Should -Throw
    }
}

Describe 'Finding the class of a database property' {
    It 'finds the class of <_> by its name' -ForEach $knownTypes {
        [DatabasePropertiesBase]::GetPropertyClass($_).Name | Should -Be "notion_$($_)_database_property"
    }
}
