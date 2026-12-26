BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'An entry without an id' {
    It 'Should be refused in <Type>, with the fields that were given' -ForEach @(
        @{ Type = 'people' }
        @{ Type = 'relation' }
    ) {
        InModuleScope Notion -Parameters @{ Type = $Type } {
            param ($Type)
            { [PagePropertiesBase]::ConvertFromObject(@{ $Type = @(@{ id = 'a' }, @{ page_id = 'b' }) }) } |
                Should -Throw "*$Type*needs an id*page_id*"
            { [PagePropertiesBase]::ConvertFromObject(@{ $Type = @('') }) } | Should -Throw "*needs an id*"
        }
    }

    It 'Should not matter for an empty list, and ids and objects still work: <Type>' -ForEach @(
        @{ Type = 'people' }
        @{ Type = 'relation' }
    ) {
        InModuleScope Notion -Parameters @{ Type = $Type } {
            param ($Type)
            [PagePropertiesBase]::ConvertFromObject(@{ $Type = @() }).ToRequest().$Type | Should -HaveCount 0
            [PagePropertiesBase]::ConvertFromObject(@{ $Type = @('a', @{ id = 'b' }) }).ToRequest().$Type.id | Should -Be 'a', 'b'
        }
    }
}
