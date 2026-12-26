BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionSelectDatabaseProperty' {
    BeforeAll {
        # The names, colors and ids of the options in the request
        function Get-SentOption
        {
            param ($Property)
            $sent = $Property.ToRequest() | ConvertTo-Json -Depth 9 -EnumsAsStrings | ConvertFrom-Json
            foreach ($option in $sent.select.options) { '{0}/{1}/{2}' -f $option.name, $option.color, $option.id }
        }
    }

    It 'Should make a property without options' {
        $property = New-NotionSelectDatabaseProperty

        $property | Should -BeOfType 'notion_select_database_property'
        $property.ToRequest() | ConvertTo-Json -Depth 9 -Compress -EnumsAsStrings | Should -BeExactly '{"select":{"options":[]}}'
    }

    It 'Should make an option from the name alone' {
        Get-SentOption (New-NotionSelectDatabaseProperty -Name 'Open') | Should -Be 'Open/default/'
    }

    It 'Should make an option with color and id' {
        Get-SentOption (New-NotionSelectDatabaseProperty -Name 'Open' -Color red -Id 'abc') | Should -Be 'Open/red/abc'
    }

    It 'Should make one property from several names' {
        $property = @('A', 'B' | New-NotionSelectDatabaseProperty)

        $property | Should -HaveCount 1
        Get-SentOption $property[0] | Should -Be 'A/default/', 'B/default/'
        Get-SentOption (New-NotionSelectDatabaseProperty -Name 'A', 'B' -Color blue) | Should -Be 'A/blue/', 'B/blue/'
    }

    It 'Should take the colors of piped objects' {
        $property = [pscustomobject]@{ Name = 'Low'; Color = 'green' }, [pscustomobject]@{ Name = 'High'; Color = 'red' } | New-NotionSelectDatabaseProperty

        Get-SentOption $property | Should -Be 'Low/green/', 'High/red/'
    }

    It 'Should refuse an id for several names and a color that does not exist' {
        { New-NotionSelectDatabaseProperty -Name 'A', 'B' -Id 'abc' } | Should -Throw -ErrorId 'IdNeedsOneName,New-NotionSelectDatabaseProperty'
        { New-NotionSelectDatabaseProperty -Name 'A' -Color 'red_background' } | Should -Throw
    }
}
