Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path
    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)
    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop
}

Describe "Page property last_visited_time" {
    It "is read and written back unchanged" {
        $json = '{"Seen":{"id":"abc","type":"last_visited_time","last_visited_time":"2026-12-26T10:00:00.000Z"}}'
        $property = [notion_pageproperties]::ConvertFromObject(($json | ConvertFrom-Json))["Seen"]
        $property | Should -BeOfType [notion_last_visited_time_page_property]
        $property.id | Should -Be "abc"
        $property.last_visited_time | Should -Be "2026-12-26T10:00:00.000Z"
        $property | ConvertTo-Json -EnumsAsStrings | Should -Match '"last_visited_time": "2026-12-26T10:00:00.000Z"'
    }

    It "stays empty when the page was never visited" {
        $json = '{"Seen":{"id":"abc","type":"last_visited_time","last_visited_time":null}}'
        $property = [notion_pageproperties]::ConvertFromObject(($json | ConvertFrom-Json))["Seen"]
        $null -eq $property.last_visited_time | Should -BeTrue
    }
}

Describe "Page property location" {
    It "keeps the value as the API returns it" {
        $json = '{"Where":{"id":"abc","type":"location","location":{"any":"value"}}}'
        $property = [notion_pageproperties]::ConvertFromObject(($json | ConvertFrom-Json))["Where"]
        $property | Should -BeOfType [notion_location_page_property]
        ($property | ConvertTo-Json -EnumsAsStrings | ConvertFrom-Json).location.any | Should -Be "value"
    }
}

Describe "Requests of the new page properties" {
    It "leaves out <Type>, which only Notion sets" -ForEach @(
        @{ Type = "button"; Value = '{}' }
        @{ Type = "location"; Value = '{"any":"value"}' }
        @{ Type = "last_visited_time"; Value = '"2026-12-26T10:00:00.000Z"' }
    ) {
        $json = '{"Column":{"id":"abc","type":"' + $Type + '","' + $Type + '":' + $Value + '}}'
        $properties = [notion_pageproperties]::ConvertFromObject(($json | ConvertFrom-Json))
        $properties["Column"].IsReadOnly() | Should -BeTrue
        $properties.ToRequest().Keys | Should -Not -Contain "Column"
    }

    It "sends a place without its empty fields" {
        $json = '{"Office":{"id":"plce","type":"place","place":{"lat":0,"lon":16.37,"name":"Vienna","address":null,"aws_place_id":null,"google_place_id":null}}}'
        $request = [notion_pageproperties]::ConvertFromObject(($json | ConvertFrom-Json)).ToRequest()
        $sent = $request | ConvertTo-Json -Depth 9 | ConvertFrom-Json -AsHashtable
        ($sent.Office.place.Keys | Sort-Object) -join "," | Should -Be "lat,lon,name"
        $sent.Office.place.lat | Should -Be 0
    }

    It "sends null to clear a place" {
        $json = '{"Office":{"id":"plce","type":"place","place":null}}'
        $request = [notion_pageproperties]::ConvertFromObject(($json | ConvertFrom-Json)).ToRequest()
        $request.Office.ContainsKey("place") | Should -BeTrue
        $null -eq $request.Office.place | Should -BeTrue
    }
}
