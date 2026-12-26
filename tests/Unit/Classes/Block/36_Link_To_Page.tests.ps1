Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path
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

Describe "notion_link_to_page_block" {
    BeforeAll {
        # The type-specific part of a block inside a complete API response
        function Read-ApiBlock
        {
            param ([string] $Json)
            $response = $Json | ConvertFrom-Json
            $user = [PSCustomObject]@{ object = "user"; id = "u1" }
            $response | Add-Member -NotePropertyMembers @{
                object           = "block"
                parent           = [PSCustomObject]@{ type = "page_id"; page_id = "p1" }
                created_time     = "2026-01-01T10:00:00.000Z"
                last_edited_time = "2026-01-01T10:00:00.000Z"
                created_by       = $user
                last_edited_by   = $user
                archived         = $false
                in_trash         = $false
            } -Force
            [notion_block]::ConvertFromObject($response)
        }
    }

    It "reads a link to <Type>" -ForEach @(
        @{ Type = "page_id" }
        @{ Type = "database_id" }
        @{ Type = "comment_id" }
    ) {
        $json = '{{"id":"b1","type":"link_to_page","link_to_page":{{"type":"{0}","{0}":"11111111-1111-4111-8111-111111111111"}}}}' -f $Type
        $block = Read-ApiBlock $json
        $block | Should -BeOfType [notion_link_to_page_block]
        $block.link_to_page.type | Should -Be $Type
        $block.link_to_page.$Type | Should -Be "11111111-1111-4111-8111-111111111111"
        foreach ($other in @("page_id", "database_id", "comment_id").Where({ $_ -ne $Type }))
        {
            $block.link_to_page.$other | Should -BeNullOrEmpty
        }
    }

    It "refuses an unknown type of target" {
        { [notion_link_to_page_block]::new("user_id", "1") } | Should -Throw
    }
}
