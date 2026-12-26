BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Update-NotionView' {
    BeforeAll {
        Start-NotionTestServer
        $view = @{ object = 'view'; id = 'v1'; name = 'Open'; type = 'table' }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should send only the name when only the name is given' {
        Add-NotionTestResponse -Body $view

        (Update-NotionView -ViewId 'v1' -Name 'New') | Should -BeOfType 'notion_view'

        $request = Get-NotionTestRequest
        $request.Method | Should -Be 'PATCH'
        $request.Path | Should -Be '/v1/views/v1'
        $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
        $request.Text | Should -Be '{"name":"New"}'
    }

    It 'Should clear <Field> with null' -ForEach @(
        @{ Field = 'filter'; Parameter = 'Filter' }, @{ Field = 'sorts'; Parameter = 'Sort' }, @{ Field = 'quick_filters'; Parameter = 'QuickFilter' }
    ) {
        Add-NotionTestResponse -Body $view
        $parameters = @{ $Parameter = $null }

        $null = Update-NotionView -ViewId 'v1' @parameters

        (Get-NotionTestRequest).Text | Should -Be "{`"$Field`":null}"
    }

    It 'Should change filter, sorts and quick filters, and remove one quick filter' {
        Add-NotionTestResponse -Body $view

        $null = Update-NotionView 'v1' -Filter @{ property = 'Done'; checkbox = @{ equals = $true } } -Sort 'Name' -QuickFilter @{ Kind = $null } -Configuration @{ type = 'table'; wrap_cells = $false }

        $body = (Get-NotionTestRequest).Body
        $body.filter.checkbox.equals | Should -BeTrue
        $body.sorts[0].property | Should -Be 'Name'
        ConvertTo-Json $body.quick_filters -Compress | Should -Be '{"Kind":null}'
        $body.configuration.wrap_cells | Should -BeFalse
    }

    It 'Should change nothing with <Name>' -ForEach @(
        @{ Name = 'an empty and, which would clear the filter'; Parameters = @{ Filter = @{ and = @() } } }
        @{ Name = 'an empty or'; Parameters = @{ Filter = @{ or = @() } } }
        @{ Name = 'an empty filter'; Parameters = @{ Filter = @{} } }
        @{ Name = 'an empty text as filter'; Parameters = @{ Filter = '' } }
        @{ Name = 'an empty list of sorts, which would clear them'; Parameters = @{ Sort = @() } }
        @{ Name = 'a sort by a timestamp'; Parameters = @{ Sort = @{ timestamp = 'last_edited_time' } } }
        @{ Name = 'a list of sorts with nothing in it'; Parameters = @{ Sort = @($null) } }
        @{ Name = 'an empty hashtable of quick filters'; Parameters = @{ QuickFilter = @{} } }
        @{ Name = 'an empty configuration'; Parameters = @{ Configuration = @{} } }
        @{ Name = 'nothing to change'; Parameters = @{} }
    ) {
        { Update-NotionView -ViewId 'v1' @Parameters -ErrorAction Stop } | Should -Throw

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should send nothing with -WhatIf' {
        Update-NotionView -ViewId 'v1' -Name 'New' -WhatIf | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should change every view of the pipeline' {
        1..2 | ForEach-Object { Add-NotionTestResponse -Body $view }

        $null = [notion_view]::ConvertFromObject([pscustomobject]@{ object = 'view'; id = 'v1'; name = 'Old' }), 'v2' | Update-NotionView -Name 'New'

        (Get-NotionTestRequest).Path | Should -Be @('/v1/views/v1', '/v1/views/v2')
        (Get-NotionTestRequest).Text | Select-Object -Unique | Should -Be '{"name":"New"}'
    }

    It 'Should return nothing but the error when Notion refuses the change' {
        Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find view'

        Update-NotionView -ViewId 'v1' -Name 'New' -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

        "$problem" | Should -Match 'Could not find view'
    }
}
