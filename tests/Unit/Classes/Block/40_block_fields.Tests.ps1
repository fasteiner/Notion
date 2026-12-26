Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path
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

Describe "Numbered list item" {
    BeforeAll {
        # The block as Notion gets it
        function Get-Request
        {
            param ($Block)
            $Block.ToRequest() | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -AsHashtable
        }
        function Read-Block
        {
            param ([string] $Json)
            [notion_block]::ConvertFromObject(($Json | ConvertFrom-Json))
        }
    }

    Context "Start and format of the list" {
        It "reads the start and the format of the list" {
            $block = Read-Block '{"type":"numbered_list_item","numbered_list_item":{"rich_text":[],"color":"default","list_start_index":5,"list_format":"letters"}}'
            $block.numbered_list_item.list_start_index | Should -Be 5
            $block.numbered_list_item.list_format | Should -Be "letters"
        }

        It "leaves them empty when Notion does not send them" {
            $block = Read-Block '{"type":"numbered_list_item","numbered_list_item":{"rich_text":[],"color":"default"}}'
            $null -eq $block.numbered_list_item.list_start_index | Should -BeTrue
            $null -eq $block.numbered_list_item.list_format | Should -BeTrue
        }

        It "does not send them, because Notion refuses them" {
            $request = Get-Request (Read-Block '{"type":"numbered_list_item","numbered_list_item":{"rich_text":[],"color":"red","list_start_index":5,"list_format":"letters"}}')
            $request.numbered_list_item.color | Should -Be "red"
            $request.numbered_list_item.Keys | Should -Not -Contain "list_start_index"
            $request.numbered_list_item.Keys | Should -Not -Contain "list_format"
        }
    }
}
