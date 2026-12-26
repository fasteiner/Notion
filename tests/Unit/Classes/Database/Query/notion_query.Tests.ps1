# Import Pester (test framework) – the module under test is imported in BeforeDiscovery
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop
}

InModuleScope -ModuleName $global:moduleName {
    Describe "Filters of a database query" {
        BeforeAll {
            function ConvertTo-CompactJson($object)
            {
                $object | ConvertTo-Json -Depth 20 -Compress -EnumsAsStrings
            }
        }

        It "Should keep <Json> the same from JSON to the class and back" -ForEach @(
            @{ Class = "notion_property_filter"; Json = '{"property":"Done","checkbox":{"equals":true}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Name","title":{"starts_with":"A"}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Text","rich_text":{"does_not_contain":"x"}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Link","url":{"ends_with":".com"}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Mail","email":{"contains":"@"}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Phone","phone_number":{"is_empty":true}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Count","number":{"greater_than_or_equal_to":4.5}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Id","unique_id":{"less_than":7}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Due","date":{"on_or_after":"today"}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Due","date":{"past_week":{}}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Files","files":{"is_not_empty":true}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Tag","select":{"equals":["A","B"]}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"State","status":{"does_not_equal":"Done"}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Tags","multi_select":{"contains":"A"}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Owner","people":{"contains":"me"}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"By","created_by":{"is_not_empty":true}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"By","last_edited_by":{"does_not_contain":"me"}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Task","relation":{"contains":"0c1f7cb280904f18924ed92965055e32"}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Check","verification":{"status":"verified"}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"Made","created_time":{"before":"2024-05-01"}}' }
            @{ Class = "notion_property_filter"; Json = '{"timestamp":"last_edited_time","last_edited_time":{"this_week":{}}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"F","formula":{"string":{"contains":"x"}}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"R","rollup":{"any":{"rich_text":{"contains":"x"}}}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"R","rollup":{"number":{"does_not_equal":42}}}' }
            @{ Class = "notion_property_filter"; Json = '{"property":"R","rollup":{"date":{"on_or_before":"2023-02-08"}}}' }
            @{ Class = "notion_compound_filter"; Json = '{"and":[{"property":"Done","checkbox":{"equals":true}},{"or":[{"property":"Tags","multi_select":{"contains":"A"}},{"property":"Tags","multi_select":{"contains":"B"}}]}]}' }
        ) {
            $fromObject = [notion_filter]::ConvertFromObject(($Json | ConvertFrom-Json))
            $fromObject.GetType().Name | Should -Be $Class
            ConvertTo-CompactJson $fromObject.ToRequest() | Should -BeExactly $Json

            $fromHashtable = [notion_filter]::ConvertFromObject(($Json | ConvertFrom-Json -AsHashtable))
            $fromHashtable.GetType().Name | Should -Be $Class
            ConvertTo-CompactJson $fromHashtable.ToRequest() | Should -BeExactly $Json
        }

        It "Should know the operators of every property type that can be filtered" {
            foreach ($type in [enum]::GetNames([notion_page_property_type]).Where({ $_ -notin @("formula", "rollup") }))
            {
                [notion_property_filter]::operators[$type] | Should -Not -BeNullOrEmpty -Because $type
            }
        }

        It "Should pass on a filter it has no class for unchanged: <Json>" -ForEach @(
            @{ Json = '{"property":"New","new_type":{"equals":"x"}}' }
            @{ Json = '{"property":"Two","number":{"greater_than":1,"less_than":5}}' }
        ) {
            $filter = [notion_filter]::ConvertFromObject(($Json | ConvertFrom-Json))
            $filter.GetType().Name | Should -Be "notion_filter"
            ConvertTo-CompactJson $filter.ToRequest() | Should -BeExactly $Json
        }

        It "Should refuse a filter that is a text" {
            { [notion_filter]::ConvertFromObject("Done = true") } | Should -Throw "*New-NotionFilter*"
        }

        It "Should refuse an empty combination" {
            { [notion_compound_filter]::new("and", @()) } | Should -Throw "*no filter to combine*"
        }
    }

    Describe "Sorts of a database query" {
        It "Should keep <Json> the same from JSON to the class and back" -ForEach @(
            @{ Json = '{"property":"Name","direction":"descending"}' }
            @{ Json = '{"timestamp":"created_time","direction":"ascending"}' }
        ) {
            [notion_sort]::ConvertFromObject(($Json | ConvertFrom-Json)).ToRequest() | ConvertTo-Json -Compress | Should -BeExactly $Json
            [notion_sort]::ConvertFromObject(($Json | ConvertFrom-Json -AsHashtable)).ToRequest() | ConvertTo-Json -Compress | Should -BeExactly $Json
        }

        It "Should refuse <Reason>" -ForEach @(
            @{ Reason = "neither property nor timestamp"; Sort = @{ direction = "ascending" } }
            @{ Reason = "property and timestamp"; Sort = @{ property = "Name"; timestamp = "created_time" } }
            @{ Reason = "an unknown direction"; Sort = @{ property = "Name"; direction = "up" } }
            @{ Reason = "an unknown timestamp"; Sort = @{ timestamp = "deleted_time" } }
        ) {
            { [notion_sort]::ConvertFromObject($Sort) } | Should -Throw
        }
    }
}
