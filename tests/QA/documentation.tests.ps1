<#
    The links of the documentation: in the repository, and in the wiki, where all pages lie in one
    folder (.build/Copy-WikiContent.ps1).
#>
BeforeDiscovery {
    $projectPath = "$PSScriptRoot/../.." | Convert-Path
    $pages = @(Get-ChildItem -Path "$projectPath/docs", "$projectPath/source/WikiSource" -Recurse -Filter '*.md')
    $testCases = $pages.ForEach({ @{ Name = $_.Name; Path = $_.FullName } })

    # The classes and enums that a user can write as [name]: the list of the type accelerators
    $accelerators = Get-Content -Path "$projectPath/source/Public/zz1_Type_Accelerator.ps1" -Raw
    $publicNames = [regex]::Matches($accelerators, '(?m)^\s*\[(?<Name>\w+)\]\s*$').ForEach({ $_.Groups['Name'].Value })
    $publicTypes = foreach ($file in Get-ChildItem -Path "$projectPath/source/Classes", "$projectPath/source/Enum" -Recurse -Filter '*.ps1')
    {
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$null, [ref]$null)
        foreach ($type in $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.TypeDefinitionAst] }, $false).Where({ $_.Name -in $publicNames }))
        {
            $properties = $type.Members.Where({ $_ -is [System.Management.Automation.Language.PropertyMemberAst] -and -not $_.IsHidden }).Name
            @{ Name = $type.Name; IsEnum = $type.IsEnum; File = $file.BaseName; Properties = @($properties) }
        }
    }
    $publicClasses = @($publicTypes).Where({ -not $_.IsEnum })
    $publicEnums = @($publicTypes).Where({ $_.IsEnum })
}

Describe 'Pages of the classes' -Tag 'helpQuality' {
    BeforeAll {
        $projectPath = "$PSScriptRoot/../.." | Convert-Path
        # The diagram of a class: 'class name { ... }' or, without members, 'class name'
        $diagrams = @{}
        foreach ($page in Get-ChildItem -Path "$projectPath/docs/Classes" -Recurse -Filter '*.md')
        {
            foreach ($match in [regex]::Matches((Get-Content -Path $page.FullName -Raw), '(?m)^\s*class (?<Name>\w+)[ \t]*(\{(?<Body>[^}]*)\})?'))
            {
                $diagrams[$match.Groups['Name'].Value] += $match.Groups['Body'].Value + ' '
            }
        }
    }

    It 'Should find the public classes and enums' -ForEach @{ Count = $publicTypes.Count; Expected = $publicNames.Count } {
        $Count | Should -BeGreaterThan 100
        $Count | Should -Be $Expected
    }

    It 'Should have a page with a diagram of <Name>' -ForEach $publicClasses {
        $diagrams.ContainsKey($Name) | Should -BeTrue -Because "a page in docs/Classes needs 'class $Name {' in its diagram"
    }

    It 'Should show every property of <Name>' -ForEach $publicClasses.Where({ $_.Properties }) {
        $missing = foreach ($property in $Properties)
        {
            if ($diagrams[$Name] -notmatch "\`$$property\b") { $property }
        }
        $missing | Should -BeNullOrEmpty -Because "the diagram of $Name has to show them"
    }

    It 'Should have a page for the enum <Name>' -ForEach $publicEnums {
        Get-ChildItem -Path "$projectPath/docs/Enums" -Recurse -Filter "$File.md" | Should -Not -BeNullOrEmpty -Because "docs/Enums needs the page $File.md"
    }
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
