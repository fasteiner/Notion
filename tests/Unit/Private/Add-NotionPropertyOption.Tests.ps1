BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Add-NotionPropertyOption' {
    It 'Should add the options with the values the command was given, and ignore its other parameters' {
        InModuleScope Notion {
            $property = [notion_select_database_property]::new()

            Add-NotionPropertyOption -Property $property -Option 'A', 'B' -Parameter @{ Color = 'red'; Name = 'B'; Verbose = $true } -Cmdlet 'not used' | Should -BeNullOrEmpty

            $property.select.options.name | Should -Be 'A', 'B'
            $property.select.options.color | Should -Be 'red', 'red'
        }
    }

    It 'Should not make an empty list, which would remove the options in Notion' {
        InModuleScope Notion {
            $property = [notion_status_database_property]::new()

            Add-NotionPropertyOption -Property $property -Option @() -Parameter @{} -Cmdlet 'not used'

            $property.ToRequest().status.ContainsKey('options') | Should -BeFalse
        }
    }
}
