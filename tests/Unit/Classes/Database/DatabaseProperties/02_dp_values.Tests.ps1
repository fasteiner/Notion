BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule

    # Types without a configuration
    $emptyTypes = 'checkbox', 'created_by', 'created_time', 'date', 'email', 'files', 'last_edited_by', 'last_edited_time',
    'people', 'phone_number', 'rich_text', 'title', 'url'

    $manifest = Join-Path -Path @(Get-Module -Name Notion)[0].ModuleBase -ChildPath 'Notion.psd1'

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

    # Notion removes the options that are not in the list. Only a missing list keeps them.
    It 'does not send the options of a <Type> that the caller did not give: <Case>' -ForEach $(
        foreach ($type in 'select', 'multi_select', 'status')
        {
            @{ Type = $type; Case = 'only a name'; Value = @{ type = $type; name = 'Prio' } }
            @{ Type = $type; Case = 'an empty configuration'; Value = @{ type = $type; $type = @{} } }
            @{ Type = $type; Case = 'the form without a type'; Value = @{ $type = @{} } }
        }
    ) {
        $request = [notion_databaseproperties]::ConvertFromObject(@{ Priority = $Value }).ToRequest()
        $request['Priority'][$Type].get_Count() | Should -Be 0
        $request['Priority'].name | Should -Be $Value.name
    }

    It 'does not send options for a new, empty <_>' -ForEach 'select', 'multi_select', 'status' {
        ("notion_$($_)_database_property" -as [type])::new().ToRequest()[$_].ContainsKey('options') | Should -BeFalse
    }

    It 'sends an empty list of a <_> when the caller gave one' -ForEach 'select', 'multi_select', 'status' {
        $request = [DatabasePropertiesBase]::ConvertFromObject(@{ type = $_; $_ = @{ options = @() } }).ToRequest()
        $request[$_].ContainsKey('options') | Should -BeTrue
        $request[$_].options.Count | Should -Be 0
    }

    # "default" would change the color of an option that exists.
    It 'sends the color of a <_> only when the caller gave one' -ForEach 'select', 'multi_select', 'status' {
        $value = @{ type = $_; $_ = @{ options = @(@{ name = 'High' }, @{ name = 'Low'; color = 'blue' }) } }
        $options = [DatabasePropertiesBase]::ConvertFromObject($value).ToRequest()[$_].options
        $options[0].ContainsKey('color') | Should -BeFalse
        $options[1].color | Should -Be 'blue'
    }

    It 'keeps an option of a <_> that is given only by its id, and takes text as a name' -ForEach 'select', 'multi_select', 'status' {
        $value = @{ type = $_; $_ = @{ options = @(@{ id = 'o1' }, 'High') } }
        $options = [DatabasePropertiesBase]::ConvertFromObject($value).ToRequest()[$_].options
        $options[0].id | Should -Be 'o1'
        $options[0].Keys | Should -Be 'id'
        $options[1].name | Should -Be 'High'
        $options[1].Keys | Should -Be 'name'
    }

    It 'refuses an option of a <_> without a name and an id' -ForEach 'select', 'multi_select', 'status' {
        $definition = @{ type = $_; $_ = @{ options = @(@{ color = 'red' }) } }
        { [DatabasePropertiesBase]::ConvertFromObject($definition) } | Should -Throw '*name*'
    }

    It 'takes an option added to a <_> that was read' -ForEach 'select', 'multi_select', 'status' {
        $property = [DatabasePropertiesBase]::ConvertFromObject(@{ id = 'a'; type = $_; $_ = @{ options = @(@{ id = 'o1'; name = 'High' }) } })
        $property.$_.options += @{ name = 'New'; color = 'red' }
        $property.ToRequest()[$_].options[1].name | Should -Be 'New'
        $property.ToRequest()[$_].options[1].color | Should -Be 'red'
    }

    It 'keeps the prefix of a unique id that the caller did not give' {
        $request = [notion_databaseproperties]::ConvertFromObject(@{ ID = @{ name = 'Nr'; unique_id = @{} } }).ToRequest()['ID']
        $request.name | Should -Be 'Nr'
        $request.unique_id.ContainsKey('prefix') | Should -BeFalse
    }

    It 'removes the prefix of a unique id when the caller wants it: <Case>' -ForEach @(
        @{ Case = 'given as null'; Property = { [DatabasePropertiesBase]::ConvertFromObject(@{ unique_id = @{ prefix = $null } }) } }
        @{ Case = 'set to null after reading'; Property = {
                $read = [DatabasePropertiesBase]::ConvertFromObject(@{ id = 'a'; type = 'unique_id'; unique_id = [pscustomobject]@{ prefix = 'TASK' } })
                $read.unique_id.prefix = $null
                $read
            }
        }
    ) {
        $request = (& $Property).ToRequest().unique_id
        $request.ContainsKey('prefix') | Should -BeTrue
        $request.prefix | Should -BeNullOrEmpty
    }

    It 'sends a prefix that was set on a new unique id' {
        $property = [notion_unique_id_database_property]::new()
        $property.unique_id.prefix = 'TASK'
        $property.ToRequest().unique_id.prefix | Should -Be 'TASK'
    }

    It 'renames a column that is given only with its new name' {
        $request = [notion_databaseproperties]::ConvertFromObject(@{ Estimate = @{ name = 'Hours' } }).ToRequest()
        $request['Estimate'].Keys | Should -Be 'name'
        $request['Estimate'].name | Should -Be 'Hours'
    }

    It 'takes a property without the type, as in the examples of Notion' {
        $given = @{ number = @{ format = 'euro' } }
        $property = [DatabasePropertiesBase]::ConvertFromObject($given)
        $property.type | Should -Be 'number'
        $property.number.format | Should -Be 'euro'
        $given.Keys | Should -Be 'number'
    }

    It 'takes the type of the caller in any case' {
        [DatabasePropertiesBase]::ConvertFromObject(@{ type = 'Date' }).type | Should -BeExactly 'date'
    }

    It 'keeps columns apart whose names differ only in case' {
        $properties = Read-Properties '{"Price":{"id":"a","name":"Price","type":"date","date":{}}}'
        $properties['price'] = $null
        $request = $properties.ToRequest()
        $request.get_Count() | Should -Be 2
        $request['Price'] | Should -Not -BeNullOrEmpty
        $request['price'] | Should -BeNullOrEmpty
    }

    It 'refuses <Case>' -ForEach @(
        @{ Case = 'an unknown type of the caller'; Value = @{ type = 'numbr'; numbr = @{} } }
        @{ Case = 'two configurations without a type'; Value = @{ number = @{}; date = @{} } }
        @{ Case = 'a wrong format'; Value = @{ type = 'number'; number = @{ format = 'shells' } } }
        @{ Case = 'a number without a configuration'; Value = @{ type = 'number' } }
        @{ Case = 'a formula without a configuration'; Value = @{ type = 'formula' } }
        @{ Case = 'a formula without an expression'; Value = @{ type = 'formula'; formula = @{ text = 'x' } } }
        @{ Case = 'a relation without a type'; Value = @{ type = 'relation'; relation = @{ database_id = 'd1' } } }
        @{ Case = 'a relation of another type'; Value = @{ type = 'relation'; relation = @{ type = 'triple_property' } } }
        @{ Case = 'a property without a type'; Value = @{ name = 'Column'; amount = 5 } }
        @{ Case = 'an empty name'; Value = @{ name = '' } }
        @{ Case = 'a rollup without a definition'; Value = @{ type = 'rollup'; name = 'Total' } }
        @{ Case = 'a rollup without a function'; Value = @{ rollup = @{ relation_property_name = 'Tasks'; rollup_property_name = 'Estimate' } } }
        @{ Case = 'a rollup without a relation'; Value = @{ rollup = @{ rollup_property_name = 'Estimate'; function = 'sum' } } }
        @{ Case = 'a rollup without a target'; Value = @{ rollup = @{ relation_property_name = 'Tasks'; function = 'sum' } } }
        @{ Case = 'a rollup with an unknown function'; Value = @{ rollup = @{ relation_property_name = 'Tasks'; rollup_property_name = 'Estimate'; function = 'summ' } } }
    ) {
        { [notion_databaseproperties]::ConvertFromObject(@{ Column = $Value }) } | Should -Throw
    }

    It 'refuses to add <Case>' -ForEach @(@{ Case = 'nothing'; Value = $null }, @{ Case = 'a text'; Value = 'date' }) {
        { [notion_databaseproperties]::new().Add('Column', $Value) } | Should -Throw
    }
}

Describe 'Finding the class of a database property' {
    It 'works in a new session outside of the module' -ForEach @(@{ Manifest = $manifest }) {
        $command = "Import-Module '$Manifest'; [DatabasePropertiesBase]::ConvertFromObject(@{ id = 'a'; type = 'number'; number = @{ format = 'euro' } }).GetType().Name"
        & (Get-Process -Id $PID).Path -NoProfile -Command $command | Should -Be 'notion_number_database_property'
    }

    It 'finds the class of <_> by its name' -ForEach $knownTypes {
        [DatabasePropertiesBase]::GetPropertyClass($_).Name | Should -Be "notion_$($_)_database_property"
    }
}
