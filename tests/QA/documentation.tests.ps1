<#
    The links of the documentation: in the repository, and in the wiki, where all pages lie in one
    folder (.build/Copy-WikiContent.ps1).
#>
BeforeDiscovery {
    $projectPath = "$PSScriptRoot/../.." | Convert-Path
    $pages = @(Get-ChildItem -Path "$projectPath/docs", "$projectPath/source/WikiSource" -Recurse -Filter '*.md')
    $testCases = $pages.ForEach({ @{ Name = $_.Name; Path = $_.FullName } })
}

Describe 'Links of the documentation' -Tag 'helpQuality' {
    BeforeAll {
        $projectPath = "$PSScriptRoot/../.." | Convert-Path
        . "$projectPath/.build/Copy-WikiContent.ps1"

        function Get-Link
        {
            # The targets of all links and pictures of a page, without the part after '#'.
            param ([string]$Path)

            [regex]::Matches((Get-Content -Path $Path -Raw), '\]\((?<Target>[^()\s]+)\)').ForEach({
                    [uri]::UnescapeDataString(($_.Groups['Target'].Value -split '#')[0])
                }).Where({ $_ })
        }

        $wikiPath = Join-Path -Path $TestDrive -ChildPath 'wiki'
        Copy-WikiContent -SourcePath "$projectPath/source/WikiSource" -DestinationPath $wikiPath
        Copy-WikiContent -SourcePath "$projectPath/docs" -DestinationPath $wikiPath
    }

    It 'Should find every page <Name> links to' -ForEach $testCases {
        $folder = Split-Path -Path $Path
        foreach ($target in @(Get-Link -Path $Path) -notmatch '^[a-z][a-z0-9+.-]*:')
        {
            Join-Path -Path $folder -ChildPath $target | Should -Exist -Because "$Name links to it"
        }
    }

    It 'Should find every page <Name> links to in the wiki' -ForEach $testCases {
        $targets = @(Get-Link -Path (Join-Path -Path $wikiPath -ChildPath $Name))
        foreach ($target in $targets -notmatch '^[a-z][a-z0-9+.-]*:')
        {
            $target | Should -Not -Match '/.*\.md$|\.md$' -Because 'a wiki page has no .md in its address'
            $file = if ($target -match '\.png$') { $target } else { "$target.md" }
            Join-Path -Path $wikiPath -ChildPath $file | Should -Exist -Because "$Name links to it"
        }
        foreach ($target in $targets -match '^https://github\.com/fasteiner/Notion/wiki/')
        {
            Join-Path -Path $wikiPath -ChildPath "$(Split-Path -Path $target -Leaf).md" | Should -Exist -Because "$Name links to it"
        }
    }

    It 'Should have no two pages of the same name' {
        $pages = Get-ChildItem -Path "$projectPath/docs", "$projectPath/source/WikiSource" -Recurse -File
        ($pages | Group-Object -Property Name).Where({ $_.Count -gt 1 }).Name | Should -BeNullOrEmpty -Because 'the wiki has only one folder'
    }

    It 'Should never ask for a token that shows on the screen' {
        $files = Get-ChildItem -Path "$projectPath/README.md", "$projectPath/docs", "$projectPath/source" -Recurse -File -Include '*.md', '*.ps1', '*.txt'
        $files | Select-String -Pattern 'Read-Host.*\|.*ConvertTo-SecureString' | Should -BeNullOrEmpty -Because 'Read-Host -AsSecureString hides it'
    }
}

Describe 'Copy-WikiContent' {
    BeforeAll {
        . "$PSScriptRoot/../../.build/Copy-WikiContent.ps1"
        $source = New-Item -ItemType Directory -Path "$TestDrive/source/Classes/Block" -Force
        Set-Content -Path "$source/04_Block.md" -NoNewline -Value @'
[a](../Parent/00_parent.md) [b](./05_Bookmark.md#example) [c](17.1_Heading.md) [d](#here)
[e](https://github.com/fasteiner/Notion/blob/main/CHANGELOG.md) ![f](./picture.png)
'@
        Copy-WikiContent -SourcePath "$TestDrive/source" -DestinationPath "$TestDrive/target"
        $page = Get-Content -Path "$TestDrive/target/04_Block.md"
    }

    It 'Should turn links between pages into wiki links' {
        $page[0] | Should -BeExactly '[a](00_parent) [b](05_Bookmark#example) [c](17.1_Heading) [d](#here)'
    }

    It 'Should leave addresses and pictures alone' {
        $page[1] | Should -BeExactly '[e](https://github.com/fasteiner/Notion/blob/main/CHANGELOG.md) ![f](./picture.png)'
    }

    It 'Should leave the source alone' {
        Get-Content -Path "$TestDrive/source/Classes/Block/04_Block.md" -TotalCount 1 | Should -Match '00_parent\.md'
    }
}
