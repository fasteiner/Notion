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

Describe "Commands that send blocks" {
    InModuleScope $moduleName {
        BeforeEach {
            $script:sent = $null
            Mock Invoke-NotionApiCall { $script:sent = $body | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json }
            Mock Test-NotionApiSettings { return $true }
        }

        It "Add-NotionBlockToPage should send nothing the API rejects" {
            $null = Add-NotionBlockToPage -pageID "page1" -Block (New-NotionParagraphBlock -RichText "Hello")
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $uri -eq "/blocks/page1/children" -and $method -eq "PATCH" }
            $sent.children[0].PSObject.Properties.Name | Sort-Object | Should -Be @("object", "paragraph", "type")
        }

        It "Add-NotionBlockToPage should send no request if there is nothing the API can create" {
            Add-NotionBlockToPage -pageID "page1" -Block ([notion_child_page_block]::new("x")) -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            Should -Invoke Invoke-NotionApiCall -Times 0 -Exactly
        }

        It "New-NotionPage should send the children in the same form" {
            $null = New-NotionPage -parent_obj @{ type = "page_id"; page_id = "p" } -Title "T" -children @((New-NotionParagraphBlock -RichText "Hello"), (New-NotionDividerBlock))
            $sent.children.Count | Should -Be 2
            $sent.children[0].PSObject.Properties.Name | Sort-Object | Should -Be @("object", "paragraph", "type")
        }

        It "New-NotionPage should send no children if there are none" {
            $null = New-NotionPage -parent_obj @{ type = "page_id"; page_id = "p" } -Title "T"
            $sent.PSObject.Properties.Name | Should -Not -Contain "children"
        }

        It "Update-NotionBlock should send only the field of the type and in_trash" {
            $block = New-NotionToggleBlock -RichText "Hello"
            $block.id = "block1"
            $block.children = @(New-NotionDividerBlock)
            $null = Update-NotionBlock -Block $block -Confirm:$false
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $uri -eq "/blocks/block1" -and $method -eq "PATCH" }
            $sent.PSObject.Properties.Name | Sort-Object | Should -Be @("in_trash", "toggle")
            $sent.toggle.rich_text[0].text.content | Should -Be "Hello"
            $sent.toggle.PSObject.Properties.Name | Should -Not -Contain "children"
        }

        It "Update-NotionBlock should not send what the API rejects in an update of a <kind> file" -ForEach @(
            @{ kind = "external"; expected = @("caption", "external") }
            @{ kind = "file"; expected = @("caption") }
        ) {
            $block = [notion_block]::ConvertFromObject([pscustomobject]@{
                    object = "block"; id = "block1"; type = "image"
                    image  = [pscustomobject]@{ type = $kind; caption = @(); $kind = [pscustomobject]@{ url = "https://example.com/a.png"; expiry_time = "2026-01-01T00:00:00.000Z" } }
                })
            $null = Update-NotionBlock -Block $block -Confirm:$false
            $sent.image.PSObject.Properties.Name | Sort-Object | Should -Be $expected
        }

        It "Update-NotionBlock should send given properties unchanged" {
            $null = Update-NotionBlock -BlockId "block1" -Properties @{ paragraph = @{ rich_text = @() } } -Confirm:$false
            $sent.paragraph.PSObject.Properties.Name | Should -Contain "rich_text"
        }
    }
}
