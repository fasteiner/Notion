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

Describe "New-NotionLinkToPageBlock" {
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
    It "links to a target with <Parameter> and sends only its id" -ForEach @(
        @{ Parameter = "PageId"; Key = "page_id" }
        @{ Parameter = "DatabaseId"; Key = "database_id" }
        @{ Parameter = "CommentId"; Key = "comment_id" }
    ) {
        $arguments = @{ $Parameter = "11111111-1111-4111-8111-111111111111" }
        $block = New-NotionLinkToPageBlock @arguments
        $block | Should -BeOfType [notion_link_to_page_block]
        $sent = Get-SentBlock $block
        $sent.type | Should -Be "link_to_page"
        $sent.link_to_page.type | Should -Be $Key
        $sent.link_to_page.$Key | Should -Be "11111111-1111-4111-8111-111111111111"
        $sent.link_to_page.PSObject.Properties.Name.Count | Should -Be 2
    }

    It "links to every page from the pipeline" {
        $blocks = [PSCustomObject]@{ id = "1" }, [PSCustomObject]@{ id = "2" } | New-NotionLinkToPageBlock
        $blocks.link_to_page.page_id | Should -Be @("1", "2")
    }

    It "links to a database from the pipeline as a database" {
        $block = [PSCustomObject]@{ object = "database"; id = "d1" } | New-NotionLinkToPageBlock
        $block.link_to_page.type | Should -Be "database_id"
        $block.link_to_page.database_id | Should -Be "d1"
        $block.link_to_page.page_id | Should -BeNullOrEmpty
    }

    It "refuses two targets at once" {
        { New-NotionLinkToPageBlock -PageId "1" -DatabaseId "2" } | Should -Throw
    }
}
