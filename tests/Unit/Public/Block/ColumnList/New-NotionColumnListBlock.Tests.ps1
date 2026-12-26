# FILE: ColumnList/New-NotionColumnListBlock.Tests.ps1
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path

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

Describe "New-NotionColumnListBlock" {
    InModuleScope $moduleName {
        It "Should create an empty column list block" {
            $result = New-NotionColumnListBlock

            $result | Should -BeOfType "notion_column_list_block"
            $result.type | Should -Be ([notion_blocktype]::column_list)
        }

        It "Should send the columns with their content as the API expects it" {
            $columns = @("left", "right").ForEach({ New-NotionColumnBlock -Children (New-NotionParagraphBlock -RichText $_) })
            $body = (New-NotionColumnListBlock -Children $columns).ToRequest() | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json

            # Nothing the API rejects, on every level
            $paragraph = $body.column_list.children[1].column.children[0]
            foreach ($level in $body, $body.column_list.children[1], $paragraph)
            {
                $level.PSObject.Properties.Name | Sort-Object | Should -Be (@("object", "type", $level.type) | Sort-Object)
            }
            $body.type | Should -Be "column_list"
            $body.column_list.children.type | Should -Be @("column", "column")
            $body.column_list.children[1].column.children[0].paragraph.rich_text[0].text.content | Should -Be "right"
        }

        It "Should refuse blocks that are not columns" {
            { New-NotionColumnListBlock -Children (New-NotionParagraphBlock -RichText "a") } | Should -Throw "*can only contain column blocks*"
        }

        It "Should read the empty object of the API" {
            $result = [notion_block]::ConvertFromObject([pscustomobject]@{ type = "column_list"; has_children = $true; column_list = [pscustomobject]@{} })
            $result | Should -BeOfType "notion_column_list_block"
            $result.column_list.children.Count | Should -Be 0
        }
    }
}
