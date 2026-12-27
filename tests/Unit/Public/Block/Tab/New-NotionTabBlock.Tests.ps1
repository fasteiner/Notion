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

Describe "New-NotionTabBlock" {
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
    It "creates a block with its tabs in order and sends them as children" {
        $block = New-NotionTabBlock -Tab (New-NotionTab -Title "Overview"), (New-NotionTab -Title "Details")
        $block | Should -BeOfType [notion_tab_block]
        $sent = Get-SentBlock $block
        $sent.type | Should -Be "tab"
        $sent.tab.children.Count | Should -Be 2
        $sent.tab.children[0].type | Should -Be "paragraph"
        $sent.tab.children.paragraph.rich_text.text.content | Should -Be @("Overview", "Details")
    }

    It "creates one block from the pipeline" {
        $block = @("Overview", "Details" | ForEach-Object { New-NotionTab -Title $_ } | New-NotionTabBlock)
        $block.Count | Should -Be 1
        $block[0].tab.children.Count | Should -Be 2
    }

    It "refuses a block that is not a paragraph" {
        { New-NotionTabBlock -Tab ([notion_divider_block]::new()) } | Should -Throw
    }
}
