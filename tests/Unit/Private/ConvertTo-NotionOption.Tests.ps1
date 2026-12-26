BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'ConvertTo-NotionOption' {
    It 'Should read <Name>' -ForEach @(
        @{ Name = 'a name'; Value = 'Low'; Expected = 'Low//' }
        @{ Name = 'a number'; Value = 2026; Expected = '2026//' }
        @{ Name = 'a hashtable'; Value = @{ name = 'Low'; color = 'green'; id = 'abc' }; Expected = 'Low/green/abc' }
        @{ Name = 'an object'; Value = [pscustomobject]@{ Name = 'Low'; Color = 'green' }; Expected = 'Low/green/' }
        @{ Name = 'an object with a number as the name'; Value = [pscustomobject]@{ Name = 2026 }; Expected = '2026//' }
    ) {
        InModuleScope Notion -Parameters @{ Value = $Value; Expected = $Expected } {
            $option = ConvertTo-NotionOption -InputObject $Value
            '{0}/{1}/{2}' -f $option.name, $option.color, $option.id | Should -Be $Expected
        }
    }

    It 'Should keep the color of an option that was read (<_>)' -ForEach 'blue', 'red' {
        InModuleScope Notion -Parameters @{ Color = $_ } {
            foreach ($class in [notion_select], [notion_status], [notion_multi_select_item])
            {
                (ConvertTo-NotionOption -InputObject $class::ConvertFromObject(@{ name = 'A'; color = $Color })).color | Should -Be $Color
            }
        }
    }

    It 'Should return only the fields that were given' {
        InModuleScope Notion { (ConvertTo-NotionOption -InputObject 'Low').Keys | Should -Be 'name' }
    }

    It 'Should throw for an option without a name' {
        InModuleScope Notion {
            { ConvertTo-NotionOption -InputObject @{ color = 'red' } } | Should -Throw
            { ConvertTo-NotionOption -InputObject '' } | Should -Throw
        }
    }
}
