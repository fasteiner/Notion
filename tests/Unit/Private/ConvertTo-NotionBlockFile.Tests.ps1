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

Describe "ConvertTo-NotionBlockFile" {
    InModuleScope $moduleName {
        It "Should return a file object unchanged" {
            $file = [notion_external_file]::new("https://example.com/a")
            [object]::ReferenceEquals((ConvertTo-NotionBlockFile -Value $file -Type image), $file) | Should -BeTrue
        }

        It "Should read a file hosted by Notion for a file block, and not its field file" {
            $file = ConvertTo-NotionBlockFile -Value @{ type = "file"; file = @{ url = "https://example.com/a" }; name = "a" } -Type file
            $file.file.url | Should -Be "https://example.com/a"
            $file.name | Should -Be "a"
        }

        It "Should take the file from a block" {
            $block = New-NotionFileBlock -Url "https://example.com/a" -Name "a"
            (ConvertTo-NotionBlockFile -Value $block -Type file).name | Should -Be "a"
        }

        It "Should throw for a block of another type" {
            { ConvertTo-NotionBlockFile -Value (New-NotionDividerBlock) -Type image } | Should -Throw "*neither a file nor a URL*"
        }
    }
}
