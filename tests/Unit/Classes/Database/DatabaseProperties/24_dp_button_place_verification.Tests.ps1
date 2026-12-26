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

Describe "Database property <Type>" -ForEach @(
    @{ Type = "button" }
    @{ Type = "place" }
    @{ Type = "verification" }
) {
    It "is read as the API returns it and keeps its type" {
        $json = '{{"Column":{{"id":"abc","name":"Column","description":null,"type":"{0}","{0}":{{}}}}}}' -f $Type
        $property = [notion_databaseproperties]::ConvertFromObject(($json | ConvertFrom-Json))["Column"]
        $property.GetType().Name | Should -Be "notion_$($Type)_database_property"
        $property | Should -BeOfType [DatabasePropertiesBase]
        $property.id | Should -Be "abc"
        $property.name | Should -Be "Column"
        $property.type | Should -Be $Type
        $sent = $property | ConvertTo-Json -EnumsAsStrings | ConvertFrom-Json -AsHashtable
        $sent.type | Should -Be $Type
        $sent[$Type] | Should -BeOfType [System.Collections.IDictionary]
        $sent[$Type].Count | Should -Be 0
    }
}
