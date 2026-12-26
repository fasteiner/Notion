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

Describe "New-NotionTab" {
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
    It "creates a paragraph with label, icon and content" {
        $tab = New-NotionTab -Title "Overview" -Icon "📋" -Children ([notion_paragraph_block]::new("Content"))
        $tab | Should -BeOfType [notion_paragraph_block]
        $sent = Get-SentBlock $tab
        $sent.type | Should -Be "paragraph"
        $sent.paragraph.rich_text[0].text.content | Should -Be "Overview"
        $sent.paragraph.icon.emoji | Should -Be "📋"
        $sent.paragraph.children[0].paragraph.rich_text[0].text.content | Should -Be "Content"
    }

    It "sends neither icon nor children when there are none" {
        $sent = Get-SentBlock (New-NotionTab -Title "Overview")
        $sent.paragraph.PSObject.Properties.Name | Should -Not -Contain "icon"
        $sent.paragraph.PSObject.Properties.Name | Should -Not -Contain "children"
    }
}
