BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Assert-NotionField' {
    It 'accepts a field that is there, also when it is null: <Name>' -ForEach @(
        @{ Name = 'a table'; Value = @{ type = 'number'; number = $null } }
        @{ Name = 'an object'; Value = [PSCustomObject]@{ type = 'number'; number = $null } }
        @{ Name = 'other capitals'; Value = @{ type = 'number'; Number = 5 } }
        @{ Name = 'null in a case-sensitive table'; Value = ('{"Number":null}' | ConvertFrom-Json -AsHashtable) }
    ) {
        InModuleScope Notion -Parameters @{ Value = $Value } {
            param ($Value)
            { Assert-NotionField -Value $Value -Name 'number' } | Should -Not -Throw
        }
    }

    It 'throws when the field is missing: <Name>' -ForEach @(
        @{ Name = 'a table'; Value = @{ type = 'number'; value = 5 }; Message = "The field 'number' is missing. Given instead: value.*" }
        @{ Name = 'an object'; Value = [PSCustomObject]@{ type = 'number'; value = 5 }; Message = "The field 'number' is missing. Given instead: value.*" }
        @{ Name = 'only the type'; Value = @{ type = 'number' }; Message = "The field 'number' is missing. To send*" }
        @{ Name = 'null'; Value = $null; Message = "The field 'number' is missing. To send*" }
        @{ Name = 'a case-sensitive table'; Value = ('{"Number":5}' | ConvertFrom-Json -AsHashtable); Message = '*Given instead: Number.*' }
    ) {
        InModuleScope Notion -Parameters @{ Value = $Value; Message = $Message } {
            param ($Value, $Message)
            { Assert-NotionField -Value $Value -Name 'number' } | Should -Throw $Message
        }
    }

    It 'accepts an object that has only known fields' {
        InModuleScope Notion {
            { Assert-NotionField -Value @{ id = 'a'; type = 'divider'; object = 'block' } -Name 'divider' -Known 'object' } | Should -Not -Throw
            { Assert-NotionField -Value @{ type = 'divider'; text = 'x' } -Name 'divider' -Known 'object' } | Should -Throw '*Given instead: text.*'
        }
    }
}
