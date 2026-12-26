# FILE: Add-NotionBlockToPage.Tests.ps1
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

Describe "Add-NotionBlockToPage" {
    InModuleScope $moduleName {
        BeforeEach {
            $script:sent = [System.Collections.Generic.List[int]]::new()
            $script:texts = [System.Collections.Generic.List[string]]::new()
        }

        It "Should send 250 blocks in parts of at most 100, in order" {
            Mock Invoke-NotionApiCall {
                $sent.Add(@($body.children).Count)
                $body.children.ForEach({ $texts.Add($_.paragraph.rich_text[0].text.content) })
                return $body.children
            }
            $blocks = (1..250).ForEach({ New-NotionParagraphBlock -RichText "text $_" })
            $result = Add-NotionBlockToPage -pageID "page1" -Block $blocks

            $sent | Should -Be @(100, 100, 50)
            $texts | Should -Be ((1..250).ForEach({ "text $_" }))
            $result.Count | Should -Be 250
            $result[249] | Should -BeOfType "notion_paragraph_block"
        }

        It "Should send <count> blocks in <requests> request(s)" -ForEach @(
            @{ count = 1; requests = 1 }, @{ count = 100; requests = 1 }, @{ count = 101; requests = 2 }
        ) {
            Mock Invoke-NotionApiCall { return $body.children }
            $blocks = (1..$count).ForEach({ New-NotionDividerBlock })
            @(Add-NotionBlockToPage -pageID "page1" -Block $blocks).Count | Should -Be $count
            Should -Invoke Invoke-NotionApiCall -Times $requests -Exactly
        }

        It "Should stop after a failed request and say how many blocks were added" {
            Mock Invoke-NotionApiCall {
                $sent.Add(@($body.children).Count)
                return ($sent.Count -eq 2) ? $null : $body.children
            }
            $blocks = (1..250).ForEach({ New-NotionDividerBlock })
            $result = Add-NotionBlockToPage -pageID "page1" -Block $blocks -ErrorVariable problem -ErrorAction SilentlyContinue

            $sent.Count | Should -Be 2
            $result.Count | Should -Be 100
            "$problem" | Should -BeLike "*Only the first 100 of 250 blocks*"
        }
    }
}
