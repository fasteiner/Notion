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

Describe "Update-NotionBlock" {
    InModuleScope $moduleName {
        BeforeEach {
            Mock Invoke-NotionApiCall { [pscustomobject]@{ object = "block"; id = "b1"; type = "divider"; divider = @{} } }
        }

        It "Should not send the width and the rows of a table" {
            $table = New-NotionTableBlock -TableData @(, @("a", "b"))
            $table.id = "b1"
            $null = $table | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $uri -eq "/blocks/b1" -and $method -eq "PATCH" -and -not $body.table.PSObject.Properties["table_width"] -and -not $body.table.PSObject.Properties["children"]
            }
        }

        It "Should not send <missing> of a <type> that was not given" -ForEach @(
            @{ type = "to_do"; content = @{}; missing = "color", "checked" }
            @{ type = "to_do"; content = @{ checked = $true }; missing = @("color") }
            @{ type = "paragraph"; content = @{ color = $null }; missing = @("color") }
            @{ type = "heading_2"; content = @{}; missing = "color", "is_toggleable" }
            @{ type = "callout"; content = @{}; missing = "color", "icon" }
            @{ type = "code"; content = @{}; missing = "caption", "language" }
        ) {
            $content.rich_text = @(@{ type = "text"; text = @{ content = "New" } })
            [notion_block]::ConvertFromObject(@{ id = "b1"; type = $type; $type = $content }) | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $names = $body.$type.PSObject.Properties.Name
                "rich_text" -in $names -and -not $missing.Where({ $_ -in $names }) -and ($null -eq $content.checked -or $body.$type.checked -eq $true)
            }
        }

        It "Should not delete the caption of a bookmark that was not given" {
            [notion_block]::ConvertFromObject(@{ id = "b1"; type = "bookmark"; bookmark = @{ url = "https://example.com" } }) | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $body.bookmark.url -eq "https://example.com" -and -not $body.bookmark.PSObject.Properties["caption"]
            }
        }

        It "Should send a field that was set later or given" {
            $block = [notion_block]::ConvertFromObject(@{ id = "b1"; type = "to_do"; to_do = @{ rich_text = @(); checked = $false } })
            $block.to_do.color = "red"
            $block | Update-NotionBlock
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                "$($body.to_do.color)" -eq "red" -and $body.to_do.checked -eq $false -and $body.to_do.rich_text.Count -eq 0
            }
        }

        It "Should say why an incomplete block cannot be sent, and send nothing" {
            $partial = [notion_block]::ConvertFromObject(@{ id = "b1"; type = "to_do"; to_do = @{ checked = $true } })
            $partial | Update-NotionBlock -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Should -Invoke Invoke-NotionApiCall -Times 0 -Exactly
            "$($problem[-1])" | Should -BeLike "*b1*to_do*rich_text*-Properties*"
            { $partial | Update-NotionBlock -ErrorAction Stop } | Should -Throw -ErrorId "BlockNotReadable,Update-NotionBlock"
        }

        It "Should name the type of a block the module does not know, and send nothing" {
            [notion_block]::ConvertFromObject(@{ id = "b1"; type = "something_new"; something_new = @{ a = 1 } }) | Update-NotionBlock -ErrorVariable problem -ErrorAction SilentlyContinue
            Should -Invoke Invoke-NotionApiCall -Times 0 -Exactly
            "$problem" | Should -BeLike "*something_new*-Properties*"
        }

        It "Should send nothing with -WhatIf" {
            Update-NotionBlock -BlockId "b1" -Properties @{ divider = @{} } -WhatIf | Should -BeNullOrEmpty
            Should -Invoke Invoke-NotionApiCall -Times 0 -Exactly
        }

        It "Should return nothing if the request fails" {
            Mock Invoke-NotionApiCall { return $null }
            Update-NotionBlock -BlockId "b1" -Properties @{ divider = @{} } | Should -BeNullOrEmpty
        }
    }
}
