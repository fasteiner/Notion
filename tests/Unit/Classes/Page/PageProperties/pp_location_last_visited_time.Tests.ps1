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
