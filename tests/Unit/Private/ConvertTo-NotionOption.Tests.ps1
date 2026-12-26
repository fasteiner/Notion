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

    It 'Should use description and group for an option that has none of its own' {
        InModuleScope Notion {
            $option = ConvertTo-NotionOption -InputObject 'Low' -Description 'Can wait' -Group 'To-do'
            $option.description | Should -Be 'Can wait'
            $option.group | Should -Be 'To-do'

            $option = ConvertTo-NotionOption -InputObject @{ name = 'Low'; description = 'Own'; group = 'Complete' } -Description 'Can wait' -Group 'To-do'
            $option.description | Should -Be 'Own'
            $option.group | Should -Be 'Complete'
        }
    }

    It 'Should keep an empty description, and treat null as not given' {
        InModuleScope Notion {
            (ConvertTo-NotionOption -InputObject 'Low' -Description '').description | Should -BeExactly ''
            (ConvertTo-NotionOption -InputObject @{ name = 'Low'; description = '' } -Description 'Can wait').description | Should -BeExactly ''
            (ConvertTo-NotionOption -InputObject 'Low' -Description $null).Keys | Should -Be 'name'
        }
    }

    It 'Should leave a group alone that was read, it can have a name of its own' {
        InModuleScope Notion {
            $option = [notion_status_option]::ConvertFromObject(@{ id = 'o1'; name = 'A'; group = 'complete'; read_group = 'complete' })
            (ConvertTo-NotionOption -InputObject $option).group | Should -BeExactly 'complete'
            $option.group = 'to-do'
            (ConvertTo-NotionOption -InputObject $option).group | Should -BeExactly 'To-do'
        }
    }

    It 'Should send -Group as Notion writes it for an option that was read without a group' {
        InModuleScope Notion {
            $option = [notion_status_option]::ConvertFromObject(@{ id = 'o1'; name = 'A' })
            (ConvertTo-NotionOption -InputObject $option -Group 'complete').group | Should -BeExactly 'Complete'
        }
    }

    It 'Should not change the given object' {
        InModuleScope Notion {
            $given = @{ name = 'Low' }
            $null = ConvertTo-NotionOption -InputObject $given -Description 'Can wait' -Group 'To-do' -Color red
            $given.Keys | Should -Be 'name'
        }
    }

    It 'Should throw for an option without a name' {
        InModuleScope Notion {
            { ConvertTo-NotionOption -InputObject @{ color = 'red' } } | Should -Throw
            { ConvertTo-NotionOption -InputObject '' } | Should -Throw
        }
    }
}
