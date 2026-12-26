Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../.." | Convert-Path

    if (-not $ProjectName) {
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    Write-Debug "ProjectName: $ProjectName"
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop -PassThru
}

Describe "ConvertTo-NotionBlockRequest" {
    InModuleScope $moduleName {
        It "Should convert every block, without a warning" {
            $result = ConvertTo-NotionBlockRequest -Block (New-NotionDividerBlock), (New-NotionParagraphBlock -RichText "a") -WarningVariable warning
            $result.type | Should -Be @("divider", "paragraph")
            $warning | Should -BeNullOrEmpty
        }

        It "Should leave out blocks the API cannot create, on every level, and warn" {
            $toggle = New-NotionToggleBlock -RichText "t"
            $toggle.children = @([notion_child_page_block]::new("x"), (New-NotionDividerBlock))
            $result = @(ConvertTo-NotionBlockRequest -Block $toggle, ([notion_link_preview_block]::new("https://example.com")) -WarningVariable warning -WarningAction SilentlyContinue)

            $result.Count | Should -Be 1
            $result[0].toggle.children.type | Should -Be @("divider")
            "$warning" | Should -BeLike "2 block(s) left out*child_page, link_preview*"
        }

        It "Should return nothing for an empty list" {
            ConvertTo-NotionBlockRequest -Block @() | Should -BeNullOrEmpty
        }
    }
}
