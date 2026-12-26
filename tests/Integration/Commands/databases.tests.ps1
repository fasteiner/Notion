BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'The database commands against Notion' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
    BeforeAll {
        $livePage = New-NotionTestPage
        $database = New-NotionDatabase -Parent (New-NotionParent -Type 'page_id' -Id $livePage.id) -Title 'Groceries' -Properties @{
            Name  = New-NotionTitleDatabaseProperty
            Price = New-NotionNumberDatabaseProperty -Format 'euro'
            Done  = New-NotionCheckboxDatabaseProperty
            Due   = New-NotionDateDatabaseProperty
        }
        $entries = foreach ($number in 1..3)
        {
            New-NotionPage -Parent (New-NotionParent -Type 'database_id' -Id $database.id) -Properties @{
                Name  = @{ type = 'title'; title = @(@{ type = 'text'; text = @{ content = "Entry $number" } }) }
                Price = @{ type = 'number'; number = 1.5 * $number }
                Done  = @{ type = 'checkbox'; checkbox = ($number -eq 3) }
                Due   = @{ type = 'date'; date = @{ start = "2026-05-0$number" } }
            }
        }
    }

    AfterAll { Remove-NotionTestPage }

    It 'Should create the database with its properties' {
        $read = Get-NotionDatabase -DatabaseId $database.id

        -join $read.title.plain_text | Should -Be 'Groceries'
        $read.properties.Keys | Sort-Object | Should -Be 'Done', 'Due', 'Name', 'Price'
        "$($read.properties['Price'].number.format)" | Should -Be 'euro'
    }

    It 'Should create the entries with their values' {
        $entries | Should -HaveCount 3
        $entries[1].properties['Price'].number | Should -Be 3
    }

    It 'Should find entries with a filter and a sort' {
        $open = New-NotionFilter -Property 'Done' -Type checkbox -Operator equals -Value $false
        $found = @(Get-NotionDatabaseEntry -DatabaseId $database.id -Filter $open -Sort (New-NotionSort -Property 'Due' -Descending) -First 10)

        $found.ForEach({ -join $_.properties['Name'].title.plain_text }) | Should -Be 'Entry 2', 'Entry 1'
    }

    It 'Should find entries with two conditions' {
        $filter = New-NotionFilter -And @(
            New-NotionFilter -Property 'Price' -Type number -Operator greater_than -Value 2
            New-NotionFilter -Property 'Due' -Type date -Operator before -Value '2026-05-03'
        )

        @(Get-NotionDatabaseEntry -DatabaseId $database.id -Filter $filter) | Should -HaveCount 1
    }

    It 'Should change one value and leave the others' {
        $null = Update-NotionPage -PageId $entries[0].id -Properties @{ Price = @{ type = 'number'; number = 9 } } -Confirm:$false

        $read = Get-NotionPage -PageId $entries[0].id
        $read.properties['Price'].number | Should -Be 9
        -join $read.properties['Name'].title.plain_text | Should -Be 'Entry 1'
    }

    It 'Should read one property of an entry' {
        $id = $entries[1].properties['Price'].id

        (Get-NotionPageProperty -PageId $entries[1].id -PropertyId $id).number | Should -Be 3
    }

    It 'Should add a property and remove it only when asked to' {
        $null = Add-NotionDatabaseProperty -DatabaseId $database.id -PropertyName 'Shop' -Property (New-NotionRichTextDatabaseProperty) -Confirm:$false
        (Get-NotionDatabase -DatabaseId $database.id).properties.Keys | Should -Contain 'Shop'

        $null = Remove-NotionDatabaseProperty -DatabaseId $database.id -Property 'Shop' -WhatIf
        (Get-NotionDatabase -DatabaseId $database.id).properties.Keys | Should -Contain 'Shop'

        $null = Remove-NotionDatabaseProperty -DatabaseId $database.id -Property 'Shop' -Confirm:$false
        $left = (Get-NotionDatabase -DatabaseId $database.id).properties.Keys
        $left | Should -Not -Contain 'Shop'
        $left | Should -Contain 'Price'
    }

    It 'Should rename the database and leave its properties' {
        $null = Update-NotionDatabase -DatabaseId $database.id -Title 'Shopping' -Confirm:$false

        $read = Get-NotionDatabase -DatabaseId $database.id
        -join $read.title.plain_text | Should -Be 'Shopping'
        $read.properties.Count | Should -Be 4
    }

    It 'Should move the database to the trash and back' {
        $null = Remove-NotionDatabase -DatabaseId $database.id -Confirm:$false
        (Get-NotionDatabase -DatabaseId $database.id).in_trash | Should -BeTrue

        $null = Restore-NotionDatabase -DatabaseId $database.id -Confirm:$false
        (Get-NotionDatabase -DatabaseId $database.id).in_trash | Should -BeFalse
    }

    # The search finds a new page only after a while, so only that it answers is checked.
    It 'Should search pages and stop at -First' {
        $found = @(Search-Notion -Type page -First 2 -ErrorAction Stop)

        $found.Count | Should -BeLessOrEqual 2
        $found | Should -BeOfType 'notion_page'
    }

    It 'Should read the integration as a user' {
        (Get-NotionUser -UserId 'me').type | Should -Be 'bot'
    }
}
