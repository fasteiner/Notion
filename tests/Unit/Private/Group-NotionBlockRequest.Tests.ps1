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

Describe "Group-NotionBlockRequest" {
    InModuleScope $moduleName {
        It "Should put <count> blocks into parts of <sizes>" -ForEach @(
            @{ count = 1; sizes = @(1) }
            @{ count = 100; sizes = @(100) }
            @{ count = 101; sizes = 100, 1 }
        ) {
            $requests = ConvertTo-NotionBlockRequest -Block @(1..$count | ForEach-Object { New-NotionDividerBlock })
            $parts = @(Group-NotionBlockRequest -Block $requests)
            $parts.ForEach({ $_.Blocks.Count }) | Should -Be $sizes
            $parts.ForEach({ $_.Later.Count }) | Should -Be @($sizes.ForEach({ 0 }))
        }

        It "Should begin a new part before 1,000 blocks with their children" {
            $toggles = foreach ($number in 1..11)
            {
                $toggle = New-NotionToggleBlock -RichText "$number"
                $toggle.addChildren(@(1..99 | ForEach-Object { New-NotionDividerBlock }))
                $toggle
            }
            $parts = @(Group-NotionBlockRequest -Block (ConvertTo-NotionBlockRequest -Block $toggles))
            $parts.ForEach({ $_.Blocks.Count }) | Should -Be 10, 1
        }

        It "Should list what does not fit, with its place in the part" {
            $table = New-NotionTableBlock -TableData @(1..130 | ForEach-Object { , @("$_") })
            $blocks = @(1..100 | ForEach-Object { New-NotionDividerBlock }) + (New-NotionDividerBlock) + $table
            $parts = @(Group-NotionBlockRequest -Block (ConvertTo-NotionBlockRequest -Block $blocks))

            $parts[0].Later.Count | Should -Be 0
            $parts[1].Later.Count | Should -Be 1
            $parts[1].Later[0].Path | Should -Be @(1)
            $parts[1].Later[0].Children.Count | Should -Be 30
            $parts[1].Blocks[1].table.children.Count | Should -Be 100
        }
    }
}
