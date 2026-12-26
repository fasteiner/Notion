# FILE: Get-NotionBlock.Tests.ps1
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

Describe "Get-NotionBlock" {
    InModuleScope $moduleName {
        BeforeEach {
            # page > toggle > (paragraph, child page), page > divider
            Mock Invoke-NotionApiCall {
                $toggle = @{ object = "block"; id = "toggle"; type = "toggle"; has_children = $true; toggle = @{ rich_text = @(); color = "default" } }
                switch ($uri)
                {
                    "/blocks/page" { return [pscustomobject]@{ object = "block"; id = "page"; type = "child_page"; has_children = $true; child_page = @{ title = "Page" } } }
                    "/blocks/page/children"
                    {
                        return @(
                            [pscustomobject]$toggle
                            [pscustomobject]@{ object = "block"; id = "divider"; type = "divider"; has_children = $false; divider = @{} }
                        )
                    }
                    "/blocks/toggle/children"
                    {
                        return @(
                            [pscustomobject]@{ object = "block"; id = "text"; type = "paragraph"; has_children = $false; paragraph = @{ rich_text = @(); color = "default" } }
                            [pscustomobject]@{ object = "block"; id = "subpage"; type = "child_page"; has_children = $true; child_page = @{ title = "Sub" } }
                        )
                    }
                    default { throw "unexpected request $uri" }
                }
            }
        }

        It "Should return the block with its children and their children" {
            $result = Get-NotionBlock -BlockId "page"

            $result | Should -BeOfType "notion_child_page_block"
            $result.children.id | Should -Be @("toggle", "divider")
            $result.children[0].children.id | Should -Be @("text", "subpage")
        }

        It "Should not read the content of child pages inside the block" {
            $null = Get-NotionBlock -BlockId "page"
            Should -Invoke Invoke-NotionApiCall -Times 0 -Exactly -ParameterFilter { $uri -eq "/blocks/subpage/children" }
            Should -Invoke Invoke-NotionApiCall -Times 3 -Exactly
        }

        It "Should stop at the maximum depth <depth>" -ForEach @(@{ depth = 0; requests = 1 }, @{ depth = 1; requests = 2 }) {
            $result = Get-NotionBlock -BlockId "page" -maxDepth $depth
            $result.id | Should -Be "page"
            Should -Invoke Invoke-NotionApiCall -Times $requests -Exactly
        }

        It "Should take <Name> from the pipeline" -ForEach @(
            @{ Name = "an ID"; Source = { "page" } }
            @{ Name = "a block"; Source = { $block = [notion_divider_block]::new(); $block.id = "page"; $block } }
            @{ Name = "a page"; Source = { $page = [notion_page]::new(); $page.id = "page"; $page } }
        ) {
            $result = & $Source | Get-NotionBlock
            $result.id | Should -Be "page"
            $result.children.id | Should -Be @("toggle", "divider")
        }

        It "Should return nothing if the block cannot be read" {
            Mock Invoke-NotionApiCall { return $null }
            Get-NotionBlock -BlockId "gone" -ErrorVariable problem | Should -BeNullOrEmpty
            $problem | Should -BeNullOrEmpty
        }

        It "Should not send the children when the block is updated" {
            $block = Get-NotionBlock -BlockId "page"
            Mock Invoke-NotionApiCall { $script:updateBody = $body; return $null }
            Update-NotionBlock -Block $block -Confirm:$false -ErrorAction SilentlyContinue
            ($updateBody | ConvertTo-Json -Depth 20) | Should -Not -BeLike "*children*"
            $updateBody.child_page.title | Should -Be "Page"
        }
    }
}
