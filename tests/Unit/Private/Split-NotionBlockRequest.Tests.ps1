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

Describe "Split-NotionBlockRequest" {
    InModuleScope $moduleName {
        It "Should leave blocks that fit unchanged" {
            $request = (New-NotionToggleBlock -RichText "a" -Children (New-NotionDividerBlock)).ToRequest()
            Split-NotionBlockRequest -Block $request | Should -BeNullOrEmpty
            $request.toggle.children.Count | Should -Be 1
        }

        It "Should return what does not fit, with its place" {
            $deep = New-NotionToggleBlock -RichText "2" -Children (New-NotionDividerBlock)
            $request = (New-NotionToggleBlock -RichText "0" -Children (New-NotionDividerBlock), (New-NotionToggleBlock -RichText "1" -Children $deep)).ToRequest()
            $later = @(Split-NotionBlockRequest -Block (New-NotionDividerBlock).ToRequest(), $request)

            $later.Count | Should -Be 1
            $later[0].Path | Should -Be @(1, 1, 0)
            $later[0].Children[0].type | Should -Be "divider"
        }
    }
}
