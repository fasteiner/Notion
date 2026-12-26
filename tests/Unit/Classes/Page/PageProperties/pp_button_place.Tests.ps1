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

Describe "Page property button" {
    It "is read as the API returns it" {
        $json = '{"Send update":{"id":"btnA","type":"button","button":{}}}'
        $property = [notion_pageproperties]::ConvertFromObject(($json | ConvertFrom-Json))["Send update"]
        $property | Should -BeOfType [notion_button_page_property]
        $property.id | Should -Be "btnA"
        $property.type | Should -Be "button"
        $property.button.Count | Should -Be 0
    }
}

Describe "Page property place" {
    It "is read as the API returns it and written back unchanged" {
        $json = '{"Office":{"id":"plce","type":"place","place":{"lat":37.7749,"lon":-122.4194,"name":"San Francisco","address":null,"aws_place_id":null,"google_place_id":"g1"}}}'
        $property = [notion_pageproperties]::ConvertFromObject(($json | ConvertFrom-Json))["Office"]
        $property | Should -BeOfType [notion_place_page_property]
        $property.id | Should -Be "plce"
        $sent = ($property | ConvertTo-Json -EnumsAsStrings | ConvertFrom-Json).place
        $sent.lat | Should -Be 37.7749
        $sent.lon | Should -Be -122.4194
        $sent.name | Should -Be "San Francisco"
        $sent.google_place_id | Should -Be "g1"
    }

    It "stays empty when the property is empty" {
        $json = '{"Office":{"id":"plce","type":"place","place":null}}'
        $property = [notion_pageproperties]::ConvertFromObject(($json | ConvertFrom-Json))["Office"]
        $property | Should -BeOfType [notion_place_page_property]
        $null -eq $property.place | Should -BeTrue
    }

    It "accepts the coordinates 0, 0" {
        $place = [notion_place]::ConvertFromObject(@{ lat = 0; lon = 0 })
        $place.lat | Should -Be 0
        $place.lon | Should -Be 0
    }

    It "refuses <Case>" -ForEach @(
        @{ Case = "a latitude over 90"; Value = @{ lat = 90.1; lon = 0 } }
        @{ Case = "a longitude under -180"; Value = @{ lat = 0; lon = -180.1 } }
        @{ Case = "a place with a name only"; Value = @{ name = "Vienna" } }
    ) {
        { [notion_place]::ConvertFromObject($Value) } | Should -Throw
    }
}
