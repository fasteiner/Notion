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

Describe "What the file classes write to the streams" {
    InModuleScope $moduleName {
        BeforeAll {
            $address = "https://example.com/a?X-Amz-Signature=secret"
            $caption = @(@{ type = "text"; text = @{ content = "cap"; link = @{ url = "https://example.com" } }; annotations = @{ bold = $true; color = "red" }; plain_text = "cap" })
            # As in a script that is run with -Verbose
            $VerbosePreference = "Continue"
        }

        It "Should neither warn nor show the address of a file when a <type> block with a file of the kind <kind> is read" -ForEach @(
            foreach ($type in "image", "video", "pdf", "file", "audio")
            {
                foreach ($kind in "file", "external")
                {
                    @{ type = $type; kind = $kind }
                }
            }
        ) {
            $json = @{ object = "block"; id = "1"; type = $type; $type = @{ type = $kind; name = "a"; caption = $caption; $kind = @{ url = $address; expiry_time = "2026-01-01T00:00:00.000Z" } } } | ConvertTo-Json -Depth 20
            $output = & { [notion_block]::ConvertFromObject(($json | ConvertFrom-Json)) } 3>&1 4>&1

            $output.Where({ $_ -is [notion_block] }).$type.$kind.url | Should -Be $address
            $output.Where({ $_ -is [System.Management.Automation.WarningRecord] }) | Should -BeNullOrEmpty
            "$($output.Where({ $_ -isnot [notion_block] }))" | Should -Not -BeLike "*secret*"
        }

        It "Should neither warn nor show the address when a file is created: <name>" -ForEach @(
            @{ name = "external"; create = { New-NotionFile -Type external -Url $address -Name "a" -Caption $caption } }
            @{ name = "hosted"; create = { New-NotionFile -Type file -Url $address -Name "a" -Caption $caption -ExpiryTime "2026-01-01" } }
            @{ name = "hosted, without a name"; create = { [notion_hosted_file]::new($address, "2026-01-01") } }
            @{ name = "without an address"; create = { [notion_file]::new("file", "a", $caption) } }
            @{ name = "from a text"; create = { [notion_external_file]::ConvertFromObject($address) } }
            @{ name = "file block"; create = { [notion_file_block]::new("a", $caption, $address) } }
        ) {
            $output = & $create 3>&1 4>&1
            $output.Where({ $_ -is [System.Management.Automation.WarningRecord] }) | Should -BeNullOrEmpty
            "$($output.Where({ $_ -is [System.Management.Automation.VerboseRecord] }))" | Should -Not -BeLike "*secret*"
        }
    }
}
