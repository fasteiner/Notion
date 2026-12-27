BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

BeforeDiscovery {
    $propertyCases = @('title', 'rich_text', 'number', 'select', 'multi_select', 'date', 'people', 'files', 'checkbox',
        'url', 'email', 'phone_number', 'formula', 'created_time', 'created_by', 'last_edited_time', 'last_edited_by',
        'unique_id').ForEach({ @{ Type = $_ } })
}

Describe 'Every page property type, read back' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
    BeforeAll {
        $livePage = New-NotionTestPage
        # Made without the module, so the reading is tested on its own.
        $columns = @{ 'p title' = @{ title = @{} }; 'p formula' = @{ formula = @{ expression = '1 + 1' } } }
        foreach ($type in 'rich_text', 'number', 'select', 'multi_select', 'date', 'people', 'files', 'checkbox', 'url',
            'email', 'phone_number', 'created_time', 'created_by', 'last_edited_time', 'last_edited_by')
        {
            $columns["p $type"] = @{ $type = @{} }
        }
        $columns['p unique_id'] = @{ unique_id = @{ prefix = 'PST' } }
        $database = Invoke-NotionLive -Method POST -Path '/databases' -Body @{
            parent     = @{ type = 'page_id'; page_id = $livePage.id }
            title      = @(@{ text = @{ content = 'All types' } })
            properties = $columns
        }
        $values = @{
            'p title'        = @{ title = @(@{ text = @{ content = 'Two ' } }, @{ text = @{ content = 'parts' } }) }
            'p rich_text'    = @{ rich_text = @(@{ text = @{ content = 'Text' } }) }
            'p number'       = @{ number = 3.7 }
            'p select'       = @{ select = @{ name = 'One' } }
            'p multi_select' = @{ multi_select = @(@{ name = 'One' }, @{ name = 'Two' }) }
            'p date'         = @{ date = @{ start = '2026-05-01' } }
            'p files'        = @{ files = @(@{ name = 'page'; external = @{ url = 'https://www.notion.com' } }) }
            'p checkbox'     = @{ checkbox = $true }
            'p url'          = @{ url = 'https://www.notion.com' }
            'p email'        = @{ email = 'someone@example.com' }
            'p phone_number' = @{ phone_number = '+43 000' }
        }
        $parent = @{ database_id = $database.id }
        $full = Invoke-NotionLive -Method POST -Path '/pages' -Body @{ parent = $parent; properties = $values }
        $empty = Invoke-NotionLive -Method POST -Path '/pages' -Body @{ parent = $parent; properties = @{} }
        $fullPage = Get-NotionPage -PageId $full.id
        $emptyPage = Get-NotionPage -PageId $empty.id
    }

    AfterAll { Remove-NotionTestPage }

    It 'Should read a <Type> with a value' -ForEach $propertyCases {
        $fullPage | Should -BeOfType 'notion_page'
        $fullPage.properties["p $Type"] | Should -BeOfType "notion_$($Type)_page_property"
    }

    It 'Should read an empty <Type>' -ForEach $propertyCases {
        $emptyPage | Should -BeOfType 'notion_page'
        $emptyPage.properties["p $Type"] | Should -BeOfType "notion_$($Type)_page_property"
    }
}

# What the API cannot create (special formulas and rollups): an existing page, only read.
Describe 'An existing page with every property type' -Tag 'Integration' -Skip:(-not ($env:NOTION_BEARER_TOKEN -and $env:TEST_PAGE_PAGE_PROPERTIES)) {
    BeforeAll { Connect-NotionLive }
    AfterAll { Remove-NotionTestPage }

    It 'Should convert every property' {
        $page = Get-NotionPage -PageId $env:TEST_PAGE_PAGE_PROPERTIES -ErrorAction Stop
        $page | Should -BeOfType 'notion_page'
        foreach ($property in $page.properties.GetEnumerator())
        {
            $property.Value | Should -BeOfType "notion_$($property.Value.type)_page_property"
        }
    }
}
