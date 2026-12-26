BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionDatabaseProperty' {
    It 'Should find the command of a type with a Turkish culture' {
        $culture = [cultureinfo]::CurrentCulture
        try
        {
            [cultureinfo]::CurrentCulture = 'tr-TR'
            (New-NotionDatabaseProperty -Type unique_id -Prefix 'TASK').unique_id.prefix | Should -Be 'TASK'
        }
        finally { [cultureinfo]::CurrentCulture = $culture }
    }

    It 'Should make a property of the type <Type>' -ForEach @(
        @{ Type = 'checkbox'; Arguments = @{  } }
        @{ Type = 'created_by'; Arguments = @{  } }
        @{ Type = 'created_time'; Arguments = @{  } }
        @{ Type = 'date'; Arguments = @{  } }
        @{ Type = 'email'; Arguments = @{  } }
        @{ Type = 'files'; Arguments = @{  } }
        @{ Type = 'formula'; Arguments = @{ Expression = 'now()' } }
        @{ Type = 'last_edited_by'; Arguments = @{  } }
        @{ Type = 'last_edited_time'; Arguments = @{  } }
        @{ Type = 'multi_select'; Arguments = @{  } }
        @{ Type = 'number'; Arguments = @{  } }
        @{ Type = 'people'; Arguments = @{  } }
        @{ Type = 'phone_number'; Arguments = @{  } }
        @{ Type = 'place'; Arguments = @{  } }
        @{ Type = 'relation'; Arguments = @{ DatabaseId = 'd1' } }
        @{ Type = 'rich_text'; Arguments = @{  } }
        @{ Type = 'rollup'; Arguments = @{ RelationPropertyName = 'R'; RollupPropertyName = 'P'; Function = 'sum' } }
        @{ Type = 'select'; Arguments = @{  } }
        @{ Type = 'status'; Arguments = @{  } }
        @{ Type = 'title'; Arguments = @{  } }
        @{ Type = 'unique_id'; Arguments = @{  } }
        @{ Type = 'url'; Arguments = @{  } }
    ) {
        $property = New-NotionDatabaseProperty -Type $Type @Arguments

        $property | Should -BeOfType "notion_$($Type)_database_property"
        $property.type | Should -Be $Type
    }

    It 'Should pass the parameters on' {
        (New-NotionDatabaseProperty -Type number -Format euro).number.format | Should -Be 'euro'
        (New-NotionDatabaseProperty -Type select -Name 'A', 'B' -Color red).select.options.name | Should -Be 'A', 'B'
        (New-NotionDatabaseProperty -Type unique_id -Prefix 'TASK').unique_id.prefix | Should -Be 'TASK'
    }

    It 'Should pass description and group of options on' {
        $option = (New-NotionDatabaseProperty -Type status -Name 'Review' -Group 'In progress' -Description 'Somebody reads it').ToRequest().status.options[0]

        $option.group | Should -Be 'In progress'
        $option.description | Should -Be 'Somebody reads it'
    }

    It 'Should refuse a parameter that does not fit the type' {
        { New-NotionDatabaseProperty -Type select -Name 'A' -Group 'Complete' } | Should -Throw -ErrorId 'ParameterDoesNotFitType,New-NotionDatabaseProperty'
        { New-NotionDatabaseProperty -Type checkbox -Format euro } | Should -Throw -ErrorId 'ParameterDoesNotFitType,New-NotionDatabaseProperty'
    }

    It 'Should say which parameter is missing instead of asking for it' {
        { New-NotionDatabaseProperty -Type formula } | Should -Throw -ErrorId 'ParameterMissing,New-NotionDatabaseProperty'
    }

    It 'Should give a property of the type <_> a description' -ForEach 'number', 'select', 'title' {
        $property = New-NotionDatabaseProperty -Type $_ -PropertyDescription 'Net price'

        $property.description | Should -Be 'Net price'
        $property | Should -BeOfType "notion_$($_)_database_property"
    }

    It 'Should tell the description of the property from that of its options' {
        $property = New-NotionDatabaseProperty -Type select -Name 'Low' -Description 'Can wait' -PropertyDescription 'How soon'

        $property.description | Should -Be 'How soon'
        $property.select.options[0].description | Should -Be 'Can wait'
    }

    It 'Should have no description when none or null is given' {
        (New-NotionDatabaseProperty -Type number).description | Should -Be $null
        $null -eq (New-NotionDatabaseProperty -Type number -PropertyDescription $null).description | Should -BeTrue
        (New-NotionDatabaseProperty -Type number -PropertyDescription '').description | Should -BeExactly ''
    }

    It 'Should have a command for every type that Notion lets us make' {
        InModuleScope Notion {
            $types = foreach ($type in [enum]::GetNames([notion_database_property_type]) | Where-Object { $_ -ne 'unsupported' })
            {
                $class = [DatabasePropertiesBase]::GetPropertyClass($type)
                if ($class::new().CanWrite()) { $type }
            }
            $known = (Get-Command -Name New-NotionDatabaseProperty).Parameters['Type'].Attributes.ValidValues
            $known | Sort-Object | Should -Be ($types | Sort-Object)
        }
    }
}
