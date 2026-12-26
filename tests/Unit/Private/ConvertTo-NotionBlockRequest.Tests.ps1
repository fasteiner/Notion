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

        It "Should name the original type of a block without a class" {
            $block = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "something_new"; id = "1"; something_new = @{ a = 1 } })
            ConvertTo-NotionBlockRequest -Block $block -WarningVariable warning -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            "$warning" | Should -BeLike "1 block(s) left out*something_new"
        }

        It "Should warn if a block has children that were not read, on every level" {
            $copied = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "toggle"; id = "1"; has_children = $true; toggle = @{ rich_text = @(); color = "default" } })
            $outer = New-NotionToggleBlock -RichText "t"
            $outer.children = @($copied)
            $result = @(ConvertTo-NotionBlockRequest -Block $copied, $outer -WarningVariable warning -WarningAction SilentlyContinue)

            $result.Count | Should -Be 2
            "$warning" | Should -BeLike "2 block(s) are sent without their children*toggle*"
        }

        It "Should not warn if the children were read" {
            $block = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "toggle"; id = "1"; has_children = $true; toggle = @{ rich_text = @(); color = "default" } })
            $block.children = @(New-NotionDividerBlock)
            $null = ConvertTo-NotionBlockRequest -Block $block -WarningVariable warning -WarningAction SilentlyContinue
            $warning | Should -BeNullOrEmpty
        }

        It "Should return nothing for an empty list" {
            ConvertTo-NotionBlockRequest -Block @() | Should -BeNullOrEmpty
        }
    }
}
