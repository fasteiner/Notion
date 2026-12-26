BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'The view commands against Notion' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
    BeforeAll {
        $livePage = New-NotionTestPage
        $database = New-NotionDatabase -Parent (New-NotionParent -Type 'page_id' -Id $livePage.id) -Title 'Views' -Properties @{
            Name  = New-NotionTitleDatabaseProperty
            Price = New-NotionNumberDatabaseProperty
        }
        foreach ($number in 1..3)
        {
            $null = $database | New-NotionPage -Title "Entry $number" -Properties @{ Price = @{ type = 'number'; number = $number } }
        }
        $filter = New-NotionFilter -Property 'Price' -Type number -Operator greater_than -Value 1
        $view = New-NotionView -DatabaseId $database.id -Name 'Größer' -Type table -Filter $filter -Sort (New-NotionSort 'Price' -Descending) -Configuration @{ wrap_cells = $true }
    }

    AfterAll { Remove-NotionTestPage }

    It 'Should create a view with filter, sort and configuration' {
        $read = Get-NotionView -ViewId $view.id

        $read.name | Should -Be 'Größer'
        $read.filter.number.greater_than | Should -Be 1
        $read.sorts[0].direction | Should -Be 'descending'
        $read.configuration.wrap_cells | Should -BeTrue
    }

    It 'Should list the views of a database' {
        ($database | Get-NotionView).id | Should -Contain $view.id
    }

    It 'Should read the entries as the view shows them' {
        $entries = @($view | Get-NotionViewEntry)

        $entries.ForEach({ -join $_.properties['Name'].title.plain_text }) | Should -Be 'Entry 3', 'Entry 2'
        @(Get-NotionViewEntry -ViewId $view.id -First 1) | Should -HaveCount 1
    }

    It 'Should copy a view with all it has' {
        $source = Update-NotionView -ViewId $view.id -QuickFilter @{ Price = @{ number = @{ less_than = 9 } }; Name = @{} }

        $copy = New-NotionView -DatabaseId $database.id -Name 'Copy' -Type $source.type -Filter $source.filter -Sort $source.sorts -QuickFilter $source.quick_filters -Configuration $source.configuration

        foreach ($name in 'filter', 'sorts', 'quick_filters', 'configuration')
        {
            ConvertTo-Json $copy.$name -Depth 9 -Compress | Should -Be (ConvertTo-Json $source.$name -Depth 9 -Compress) -Because $name
        }
    }

    It 'Should change one thing and leave the others' {
        $null = Update-NotionView -ViewId $view.id -Filter $null

        $read = Get-NotionView -ViewId $view.id
        $read.filter | Should -BeNullOrEmpty
        $read.sorts | Should -HaveCount 1
        $read.name | Should -Be 'Größer'
        @(Get-NotionViewEntry -ViewId $view.id) | Should -HaveCount 3
    }

    It 'Should place a view, and delete it only when asked to' {
        $first = New-NotionView -DatabaseId $database.id -Name 'First' -Type list -Position Start
        @(Get-NotionView -DatabaseId $database.id -First 1).id | Should -Be $first.id

        $null = $first | Remove-NotionView -WhatIf
        (Get-NotionView -DatabaseId $database.id).id | Should -Contain $first.id

        $null = $first | Remove-NotionView -Confirm:$false
        (Get-NotionView -DatabaseId $database.id).id | Should -Not -Contain $first.id
    }
}
