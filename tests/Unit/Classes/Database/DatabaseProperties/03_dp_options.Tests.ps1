BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

# https://developers.notion.com/reference/property-object
Describe 'The options of a new <Type> property' -ForEach @(@{ Type = 'select' }, @{ Type = 'status' }) {
    BeforeAll { $class = "notion_$($Type)_database_property" -as [type] }

    It 'can be given to the constructor: <Case>' -ForEach @(
        @{ Case = 'name'; Arguments = @('High'); Expected = @{ name = 'High' } }
        @{ Case = 'color and name'; Arguments = @('red', 'High'); Expected = @{ name = 'High'; color = 'red' } }
    ) {
        $option = $class::new.Invoke($Arguments).ToRequest()[$Type].options[0]
        $option.Count | Should -Be $Expected.Count
        foreach ($key in $Expected.Keys) { $option[$key] | Should -Be $Expected[$key] }
    }

    It 'can be added by name, with a color and with an id' {
        $property = $class::new()
        $property.add('High')
        $property.add('red', 'Medium')
        $property.add('blue', 'o3', 'Low')
        $options = $property.ToRequest()[$Type].options
        $options.name | Should -Be 'High', 'Medium', 'Low'
        $options[1].color | Should -Be 'red'
        $options[2].id | Should -Be 'o3'
    }

    It 'are refused beyond 1000: <Case>' -ForEach @(
        @{ Case = 'name'; Arguments = @('Option') }
        @{ Case = 'color and name'; Arguments = @('red', 'Option') }
        @{ Case = 'color, id and name'; Arguments = @('red', 'o1', 'Option') }
    ) {
        $property = $class::new()
        foreach ($number in 1..1000) { $property.add("Option $number") }
        { $property.add.Invoke($Arguments) } | Should -Throw '*1000*'
        $property.$Type.options.Count | Should -Be 1000
    }

    It 'have only colors that Notion knows' {
        { $class::new('no_color', 'High') } | Should -Throw
    }

    It 'stay the same object when converted again' {
        $property = $class::new('High')
        [object]::ReferenceEquals([DatabasePropertiesBase]::ConvertFromObject($property), $property) | Should -BeTrue
    }
}

Describe 'The groups of a status property' {
    It 'are read with their options' {
        $value = '{"id":"a","type":"status","status":{"options":[{"id":"o1","name":"Not started","color":"default"}],"groups":[{"id":"g1","name":"To-do","color":"gray","option_ids":["o1"]}]}}' | ConvertFrom-Json
        $group = [DatabasePropertiesBase]::ConvertFromObject($value).status.groups[0]
        $group.id | Should -Be 'g1'
        $group.name | Should -Be 'To-do'
        $group.color | Should -Be 'gray'
        $group.option_ids | Should -Be 'o1'
    }
}

Describe 'A new relation property' {
    It 'can be made first and filled later' {
        $property = [notion_relation_database_property]::new()
        $property.relation.database_id = 'd1'
        $request = $property.ToRequest().relation
        $request.database_id | Should -Be 'd1'
        $request.type | Should -Be 'single_property'
        $request.single_property.Count | Should -Be 0
    }

    It 'is sent as <Type> with what is known of the other side' -ForEach @(
        @{ Type = 'single_property' }
        @{ Type = 'dual_property' }
    ) {
        $request = [notion_relation_database_property]::new('d1', $Type, 's1', 'Tasks').ToRequest().relation
        $request.type | Should -Be $Type
        $request[$Type].synced_property_id | Should -Be 's1'
        $request[$Type].synced_property_name | Should -Be 'Tasks'
    }

    It 'refuses a request without the database' {
        { [notion_relation_database_property]::new().ToRequest() } | Should -Throw '*database*'
    }

    It 'refuses another type' {
        { [notion_relation_database_property]::new('d1', 'triple_property', '', '') } | Should -Throw
    }
}

Describe 'A new unique id property' {
    It 'is sent with its prefix' {
        [notion_unique_id_database_property]::new('TASK').ToRequest().unique_id.prefix | Should -Be 'TASK'
    }

    It 'refuses a unique id without its configuration' {
        { [DatabasePropertiesBase]::ConvertFromObject(@{ type = 'unique_id' }) } | Should -Throw
    }
}
