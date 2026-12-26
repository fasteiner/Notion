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

Describe "New-NotionCustomBlock" {
    BeforeAll {
        # The request as Add-NotionBlockToPage sends it
        function Get-SentBlock
        {
            param ($Block)
            InModuleScope $moduleName -Parameters @{ Block = $Block } {
                $body = @{ children = @($Block) } | Remove-NullValuesFromObject
                (($body | ConvertTo-Json -EnumsAsStrings -Depth 20) | ConvertFrom-Json).children[0]
            }
        }
    }
    It "sends only the definition when there are no data sources" {
        $block = New-NotionCustomBlock -DefinitionId "d1"
        $block | Should -BeOfType [notion_custom_block]
        $sent = Get-SentBlock $block
        $sent.type | Should -Be "custom_block"
        $sent.custom_block.definition_id | Should -Be "d1"
        $sent.custom_block.PSObject.Properties.Name | Should -Be @("definition_id")
    }

    It "sends the data sources of the instance" {
        $source = [PSCustomObject]@{ key = "tasks"; data_source_id = "ds1"; property_ids_by_key = [PSCustomObject]@{ done = "Q%7DwV" } }
        $sent = Get-SentBlock (New-NotionCustomBlock -DefinitionId "d1" -DataSource $source)
        $sent.custom_block.data_sources[0].key | Should -Be "tasks"
        $sent.custom_block.data_sources[0].data_source_id | Should -Be "ds1"
        $sent.custom_block.data_sources[0].property_ids_by_key.done | Should -Be "Q%7DwV"
    }
}
