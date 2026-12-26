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

Describe "Get-NotionBlockSizeLimit" {
    InModuleScope $moduleName {
        BeforeAll {
            $children = (1..5).ForEach({ (New-NotionParagraphBlock -RichText ("a" * 1000)).ToRequest() })
        }

        It "Should keep the children that fit" {
            $one = Measure-NotionRequestSize -InputObject $children[0]
            Get-NotionBlockSizeLimit -Type "toggle" -Children $children -MaxSize ($one * 3 + 10) | Should -Be 3
        }

        It "Should keep at least one child of a <type>: <expected>" -ForEach @(
            @{ type = "table"; expected = 1 }, @{ type = "tab"; expected = 1 }, @{ type = "column"; expected = 1 }, @{ type = "toggle"; expected = 0 }
        ) {
            Get-NotionBlockSizeLimit -Type $type -Children $children -MaxSize 10 | Should -Be $expected
        }

        It "Should not count the children of the children, they are sent later" {
            $toggle = (New-NotionToggleBlock -RichText "a" -Children (New-NotionParagraphBlock -RichText ("a" * 5000))).ToRequest()
            Get-NotionBlockSizeLimit -Type "toggle" -Children $toggle -MaxSize 2000 | Should -Be 1
        }
    }
}
