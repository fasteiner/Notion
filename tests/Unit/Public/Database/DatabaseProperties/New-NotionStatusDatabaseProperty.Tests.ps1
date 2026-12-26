BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionStatusDatabaseProperty' {
    BeforeAll {
        # The names, colors and ids of the options in the request
        function Get-SentOption
        {
            param ($Property)
            $sent = $Property.ToRequest() | ConvertTo-Json -Depth 9 -EnumsAsStrings | ConvertFrom-Json
            foreach ($option in $sent.status.options) { '{0}/{1}/{2}' -f $option.name, $option.color, $option.id }
        }
    }

    It 'Should make a property without options' {
        $property = New-NotionStatusDatabaseProperty

        $property | Should -BeOfType 'notion_status_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"status":{}}'
    }

    It 'Should make an option from the name alone' {
        Get-SentOption (New-NotionStatusDatabaseProperty -Name 'Open') | Should -Be 'Open//'
    }

    It 'Should make an option with color and id' {
        Get-SentOption (New-NotionStatusDatabaseProperty -Name 'Open' -Color red -Id 'abc') | Should -Be 'Open/red/abc'
    }

    It 'Should make one property from several names' {
        $property = @('A', 'B' | New-NotionStatusDatabaseProperty)

        $property | Should -HaveCount 1
        Get-SentOption $property[0] | Should -Be 'A//', 'B//'
        Get-SentOption (New-NotionStatusDatabaseProperty -Name 'A', 'B' -Color blue) | Should -Be 'A/blue/', 'B/blue/'
    }

    It 'Should take the colors of piped objects' {
        $property = [pscustomobject]@{ Name = 'Low'; Color = 'green' }, [pscustomobject]@{ Name = 'High'; Color = 'red' } | New-NotionStatusDatabaseProperty

        Get-SentOption $property | Should -Be 'Low/green/', 'High/red/'
    }

    It 'Should take hashtables, numbers and the options of a property that was read' {
        Get-SentOption (@{ name = 'Low'; color = 'green' }, 2026 | New-NotionStatusDatabaseProperty) | Should -Be 'Low/green/', '2026//'

        $read = InModuleScope Notion {
            [DatabasePropertiesBase]::ConvertFromObject(('{"id":"x","name":"C","type":"status","status":{"options":[{"id":"1","name":"A","color":"blue"},{"id":"2","name":"B","color":"red"}]}}' | ConvertFrom-Json))
        }
        Get-SentOption ($read.status.options | New-NotionStatusDatabaseProperty) | Should -Be 'A/blue/1', 'B/red/2'
    }

    It 'Should refuse an id for several names and a color that does not exist' {
        { New-NotionStatusDatabaseProperty -Name 'A', 'B' -Id 'abc' } | Should -Throw -ErrorId 'IdNeedsOneName,New-NotionStatusDatabaseProperty'
        { New-NotionStatusDatabaseProperty -Name 'A' -Color 'red_background' } | Should -Throw
    }

    It 'Should keep the description of an option' {
        $option = (@{ name = 'A'; description = 'About A' }, 'B' | New-NotionStatusDatabaseProperty).ToRequest().status.options

        $option[0].description | Should -Be 'About A'
        $option[1].Keys | Should -Be 'name'
    }

    It 'Should put an option into a group' {
        $option = ([pscustomobject]@{ Name = 'Shipped'; Group = 'Complete' } | New-NotionStatusDatabaseProperty).ToRequest().status.options

        $option.group | Should -Be 'Complete'
    }

    It 'Should send the group of options that were read only if it was changed, the group can have a name of its own' {
        $read = InModuleScope Notion {
            [DatabasePropertiesBase]::ConvertFromObject(('{"id":"x","name":"S","type":"status","status":{"options":[{"id":"1","name":"A","color":"red"},{"id":"2","name":"B","color":"red"}],"groups":[{"id":"g","name":"Doing","color":"blue","option_ids":["1","2"]}]}}' | ConvertFrom-Json))
        }
        $read.status.options[1].group = 'Complete'
        $options = ($read.status.options | New-NotionStatusDatabaseProperty).ToRequest().status.options

        $options[0].Keys | Should -Not -Contain 'group'
        $options[1].group | Should -Be 'Complete'
    }

    It 'Should give all options the description, except those with their own' {
        $options = ('A', @{ name = 'B'; description = 'Own' }, 2026 | New-NotionStatusDatabaseProperty -Description 'Can wait').ToRequest().status.options

        $options.name | Should -Be 'A', 'B', '2026'
        $options.description | Should -Be 'Can wait', 'Own', 'Can wait'
    }

    It 'Should remove a description only with an empty text, not with a variable that is null' {
        $option = (New-NotionStatusDatabaseProperty -Name 'A' -Id 'o1' -Description '').ToRequest().status.options[0]
        $option.ContainsKey('description') | Should -BeTrue
        $option.description | Should -BeNullOrEmpty

        (New-NotionStatusDatabaseProperty -Name 'A' -Description $null).ToRequest().status.options[0].Keys | Should -Be 'name'
    }

    It 'Should take 1000 options and refuse one more' {
        (New-NotionStatusDatabaseProperty -Name (1..1000)).status.options | Should -HaveCount 1000
        { New-NotionStatusDatabaseProperty -Name (1..1001) } | Should -Throw '*1000*'
    }

    It 'Should never return a part of the options, Notion would remove the others: <Name>' -ForEach @(
        @{ Name = 'too many'; Options = 1..1001 }
        @{ Name = 'one without a name'; Options = 'A', @{ color = 'red' }, 'B' }
    ) {
        $result = 'nothing'
        try { $result = New-NotionStatusDatabaseProperty -Name $Options -ErrorAction SilentlyContinue } catch { $failure = $_ }

        $result | Should -Be 'nothing'
        $failure.FullyQualifiedErrorId | Should -Be 'InvalidOption,New-NotionStatusDatabaseProperty'
    }

    It 'Should put all options into the group, except those with their own' {
        $options = ('A', @{ name = 'B'; group = 'Complete' } | New-NotionStatusDatabaseProperty -Group 'In progress').ToRequest().status.options

        $options.group | Should -Be 'In progress', 'Complete'
    }

    It 'Should send the group as Notion writes it: <Given>' -ForEach @(
        @{ Given = 'complete'; Sent = 'Complete' }
        @{ Given = 'TO-DO'; Sent = 'To-do' }
        @{ Given = 'in Progress'; Sent = 'In progress' }
    ) {
        (New-NotionStatusDatabaseProperty -Name 'A' -Group $Given).ToRequest().status.options[0].group | Should -BeExactly $Sent
        (@{ name = 'A'; group = $Given } | New-NotionStatusDatabaseProperty).ToRequest().status.options[0].group | Should -BeExactly $Sent
        (New-NotionDatabaseProperty -Type status -Name 'A' -Group $Given).ToRequest().status.options[0].group | Should -BeExactly $Sent
    }

    It 'Should refuse a group that Notion does not have' {
        { New-NotionStatusDatabaseProperty -Name 'A' -Group 'Doing' } | Should -Throw
    }
}
