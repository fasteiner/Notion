BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionMultiSelectDatabaseProperty' {
    BeforeAll {
        # The names, colors and ids of the options in the request
        function Get-SentOption
        {
            param ($Property)
            $sent = $Property.ToRequest() | ConvertTo-Json -Depth 9 -EnumsAsStrings | ConvertFrom-Json
            foreach ($option in $sent.multi_select.options) { '{0}/{1}/{2}' -f $option.name, $option.color, $option.id }
        }
    }

    It 'Should make a property without options' {
        $property = New-NotionMultiSelectDatabaseProperty

        $property | Should -BeOfType 'notion_multi_select_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"multi_select":{}}'
    }

    It 'Should make an option from the name alone' {
        Get-SentOption (New-NotionMultiSelectDatabaseProperty -Name 'Open') | Should -Be 'Open//'
    }

    It 'Should make an option with color and id' {
        Get-SentOption (New-NotionMultiSelectDatabaseProperty -Name 'Open' -Color red -Id 'abc') | Should -Be 'Open/red/abc'
    }

    It 'Should make one property from several names' {
        $property = @('A', 'B' | New-NotionMultiSelectDatabaseProperty)

        $property | Should -HaveCount 1
        Get-SentOption $property[0] | Should -Be 'A//', 'B//'
        Get-SentOption (New-NotionMultiSelectDatabaseProperty -Name 'A', 'B' -Color blue) | Should -Be 'A/blue/', 'B/blue/'
    }

    It 'Should take the colors of piped objects' {
        $property = [pscustomobject]@{ Name = 'Low'; Color = 'green' }, [pscustomobject]@{ Name = 'High'; Color = 'red' } | New-NotionMultiSelectDatabaseProperty

        Get-SentOption $property | Should -Be 'Low/green/', 'High/red/'
    }

    It 'Should take hashtables, numbers and the options of a property that was read' {
        Get-SentOption (@{ name = 'Low'; color = 'green' }, 2026 | New-NotionMultiSelectDatabaseProperty) | Should -Be 'Low/green/', '2026//'

        $read = InModuleScope Notion {
            [DatabasePropertiesBase]::ConvertFromObject(('{"id":"x","name":"C","type":"multi_select","multi_select":{"options":[{"id":"1","name":"A","color":"blue"},{"id":"2","name":"B","color":"red"}]}}' | ConvertFrom-Json))
        }
        Get-SentOption ($read.multi_select.options | New-NotionMultiSelectDatabaseProperty) | Should -Be 'A/blue/1', 'B/red/2'
    }

    It 'Should refuse an id for several names and a color that does not exist' {
        { New-NotionMultiSelectDatabaseProperty -Name 'A', 'B' -Id 'abc' } | Should -Throw -ErrorId 'IdNeedsOneName,New-NotionMultiSelectDatabaseProperty'
        { New-NotionMultiSelectDatabaseProperty -Name 'A' -Color 'red_background' } | Should -Throw
    }

    It 'Should keep the description of an option' {
        $option = (@{ name = 'A'; description = 'About A' }, 'B' | New-NotionMultiSelectDatabaseProperty).ToRequest().multi_select.options

        $option[0].description | Should -Be 'About A'
        $option[1].Keys | Should -Be 'name'
    }

    It 'Should give all options the description, except those with their own' {
        $options = ('A', @{ name = 'B'; description = 'Own' }, 2026 | New-NotionMultiSelectDatabaseProperty -Description 'Can wait').ToRequest().multi_select.options

        $options.name | Should -Be 'A', 'B', '2026'
        $options.description | Should -Be 'Can wait', 'Own', 'Can wait'
    }

    It 'Should remove a description only with an empty text, not with a variable that is null' {
        $option = (New-NotionMultiSelectDatabaseProperty -Name 'A' -Id 'o1' -Description '').ToRequest().multi_select.options[0]
        $option.ContainsKey('description') | Should -BeTrue
        $option.description | Should -BeNullOrEmpty

        (New-NotionMultiSelectDatabaseProperty -Name 'A' -Description $null).ToRequest().multi_select.options[0].Keys | Should -Be 'name'
    }

    It 'Should take 1000 options and refuse one more' {
        (New-NotionMultiSelectDatabaseProperty -Name (1..1000)).multi_select.options | Should -HaveCount 1000
        { New-NotionMultiSelectDatabaseProperty -Name (1..1001) } | Should -Throw '*1000*'
    }

    It 'Should never return a part of the options, Notion would remove the others: <Name>' -ForEach @(
        @{ Name = 'too many'; Options = 1..1001 }
        @{ Name = 'one without a name'; Options = 'A', @{ color = 'red' }, 'B' }
    ) {
        $result = 'nothing'
        try { $result = New-NotionMultiSelectDatabaseProperty -Name $Options -ErrorAction SilentlyContinue } catch { $failure = $_ }

        $result | Should -Be 'nothing'
        $failure.FullyQualifiedErrorId | Should -Be 'InvalidOption,New-NotionMultiSelectDatabaseProperty'
    }
}
