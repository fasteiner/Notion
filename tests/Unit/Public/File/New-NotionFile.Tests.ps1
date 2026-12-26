Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

    <#
        If the QA tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    Write-Debug "ProjectName: $ProjectName"
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop -PassThru

}

Describe "New-NotionFile" {
    InModuleScope $moduleName {
        It "Should create an external file with its address" {
            $file = New-NotionFile -Type "external" -Url "https://example.com/a.png"
            $file | Should -BeOfType "notion_external_file"
            $file.type | Should -Be "external"
            $file.external.url | Should -Be "https://example.com/a.png"
        }

        It "Should create a file hosted by Notion, with its expiry time in UTC" {
            $file = New-NotionFile -Type "file" -Url "https://example.com/a.png" -ExpiryTime "2025-12-31T23:59:59Z"
            $file | Should -BeOfType "notion_hosted_file"
            $file.file.url | Should -Be "https://example.com/a.png"
            $file.file.expiry_time | Should -Be "2025-12-31T23:59:59.000Z"
        }

        It "Should create a file hosted by Notion without an expiry time" {
            $file = New-NotionFile -Type "file" -Url "https://example.com/a.png"
            $file.file.url | Should -Be "https://example.com/a.png"
            $file.file.expiry_time | Should -BeNullOrEmpty
        }

        It "Should keep name and caption together with the address, for the type <_>" -ForEach @("file", "external") {
            $file = New-NotionFile -Type $_ -Name "a.txt" -Caption "My caption" -Url "https://example.com/a.txt"
            $file.name | Should -Be "a.txt"
            $file.caption.Count | Should -Be 1
            $file.caption[0].text.content | Should -Be "My caption"
            $file.$_.url | Should -Be "https://example.com/a.txt"
        }

        It "Should take type, name and address by position" {
            $file = New-NotionFile "external" "a.txt" "https://example.com/a.txt"
            $file.name | Should -Be "a.txt"
            $file.external.url | Should -Be "https://example.com/a.txt"
            $file.caption | Should -BeNullOrEmpty
        }

        It "Should create an object without an address: <title>" -ForEach @(
            @{ title = "type"; options = @{ Type = "file" }; name = ""; caption = @() }
            @{ title = "type and name"; options = @{ Type = "external"; Name = "a.txt" }; name = "a.txt"; caption = @() }
            @{ title = "type, name and caption"; options = @{ Type = "file"; Name = "a.txt"; Caption = "c" }; name = "a.txt"; caption = @("c") }
        ) {
            $file = New-NotionFile @options
            $file.type | Should -Be $options.Type
            "$($file.name)" | Should -Be $name
            @($file.caption.ForEach({ $_.text.content })) | Should -Be $caption
        }

        It "Should reject a type that does not exist" {
            { New-NotionFile -Type "ftp" -Url "https://example.com" } | Should -Throw "*ftp*"
        }
    }
}
