BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'ConvertTo-NotionViewRequest' {
    BeforeAll {
        function Get-Request ([hashtable]$Parameter, [string]$Type)
        {
            & (Get-Module -Name Notion) { ConvertTo-NotionViewRequest -Parameter $args[0] -Type $args[1] } $Parameter $Type
        }
    }

    It 'Should return nothing for other parameters' {
        (Get-Request @{ Name = 'x'; ViewId = 'v1' }).Count | Should -Be 0
    }

    It 'Should keep null, which clears a field' {
        $request = Get-Request @{ Filter = $null; Sort = $null; QuickFilter = $null }

        $request.Keys | Sort-Object | Should -Be @('filter', 'quick_filters', 'sorts')
        $request.Values.Where({ $null -ne $_ }) | Should -BeNullOrEmpty
    }

    It 'Should send a filter that was read from a view as it is' {
        $filter = '{"property":"a","new_type":{"equals":"Done"}}' | ConvertFrom-Json
        (Get-Request @{ Filter = $filter }).filter | ConvertTo-Json -Compress | Should -Be '{"property":"a","new_type":{"equals":"Done"}}'
    }

    It 'Should refuse an empty filter object' {
        { Get-Request @{ Filter = [pscustomobject]@{} } } | Should -Throw '*empty*'
    }

    It 'Should send sorts that were read from a view' {
        $sorts = @('{"property":"]=GY","direction":"descending"}' | ConvertFrom-Json)

        ConvertTo-Json (Get-Request @{ Sort = $sorts }).sorts -Compress | Should -Be '[{"property":"]=GY","direction":"descending"}]'
    }

    It 'Should refuse a sort without a name' {
        { Get-Request @{ Sort = @('') } } | Should -Throw '*name of a property*'
    }

    It 'Should leave the type of the configuration to the caller when the type of the view is not known' {
        (Get-Request @{ Configuration = @{ type = 'board' } }).configuration.type | Should -Be 'board'
        (Get-Request @{ Configuration = @{ wrap_cells = $true } }).configuration.ContainsKey('type') | Should -BeFalse
    }

    It 'Should not change the filter object of the caller' {
        $filter = New-NotionFilter Kind select equals 'A'

        $null = Get-Request @{ QuickFilter = @{ Kind = $filter } }

        $filter.property | Should -Be 'Kind'
    }
}
