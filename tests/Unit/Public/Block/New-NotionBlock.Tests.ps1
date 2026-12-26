# FILE: New-NotionBlock.Tests.ps1
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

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

Describe "New-NotionBlock" {
    InModuleScope $moduleName {
        It "Should return only the block, without debug output" {
            Mock Write-Host { }
            @(New-NotionBlock -paragraph).Count | Should -Be 1
            @(New-NotionBlock -bookmark -Url "https://example.com").Count | Should -Be 1
            Should -Invoke Write-Host -Times 0 -Exactly
        }

        It "Should keep text and color of a <type> block" -ForEach @(
            "bulleted_list_item", "callout", "heading_1", "heading_2", "heading_3", "numbered_list_item", "paragraph", "quote", "to_do", "toggle"
        ).ForEach({ @{ type = $_ } }) {
            $select = @{ $type = $true }
            $result = New-NotionBlock @select -Text "Hello" -Color blue

            $result.type | Should -Be $type
            $result.$type.rich_text[0].plain_text | Should -Be "Hello"
            $result.$type.color | Should -Be "blue"
        }

        It "Should create an empty <type> block" -ForEach @(
            "breadcrumb", "callout", "child_database", "child_page", "code", "column", "column_list", "divider", "embed", "equation", "file", "heading_1", "heading_2", "heading_3",
            "image", "numbered_list_item", "paragraph", "pdf", "quote", "synced_block", "table", "table_of_contents", "table_row", "to_do", "toggle", "video"
        ).ForEach({ @{ type = $_ } }) {
            $select = @{ $type = $true }
            $result = New-NotionBlock @select
            @($result).Count | Should -Be 1
            $result | Should -BeOfType "notion_block"
            $result.type | Should -Be $type
        }

        It "Should create a bookmark block with url and caption" {
            $result = New-NotionBlock -bookmark -Url "https://example.com" -Caption "Example"
            $result | Should -BeOfType "notion_bookmark_block"
            $result.bookmark.url | Should -Be "https://example.com"
            $result.bookmark.caption[0].plain_text | Should -Be "Example"
        }

        It "Should create a <type> block with url and caption" -ForEach @("file", "image", "pdf", "video").ForEach({ @{ type = $_ } }) {
            $select = @{ $type = $true }
            $result = New-NotionBlock @select -Url "https://example.com/x" -Caption "Example"
            $result.$type.external.url | Should -Be "https://example.com/x"
            $result.$type.caption[0].plain_text | Should -Be "Example"
        }

        It "Should create a code block" {
            $result = New-NotionBlock -code -Text '$a = 1' -Language powershell
            $result.code.rich_text[0].plain_text | Should -Be '$a = 1'
            $result.code.language | Should -Be "powershell"
        }

        It "Should create a callout with an icon" {
            (New-NotionBlock -callout -Text "Hi" -Icon "💡").callout.icon.emoji | Should -Be "💡"
        }

        It "Should create a to-do block that is <state>" -ForEach @(@{ state = "done"; checked = $true }, @{ state = "open"; checked = $false }) {
            (New-NotionBlock -to_do -Text "Milk" -Checked:$checked).to_do.checked | Should -Be $checked
        }

        It "Should create a table" {
            (New-NotionBlock -table -TableData @(@("a", "b"), @("1", "2"))).table.table_width | Should -Be 2
        }

        It "Should write an error for the type <type>, which cannot be created" -ForEach @("link_preview", "link_to_page", "template", "unsupported").ForEach({ @{ type = $_ } }) {
            $select = @{ $type = $true }
            New-NotionBlock @select -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            $problem.Count | Should -BeGreaterThan 0
        }
    }
}
