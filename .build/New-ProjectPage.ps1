<#
    .SYNOPSIS
        Builds the project page (GitHub Pages) from the README and the files it includes.

    .DESCRIPTION
        Puts README, CONTRIBUTING, the wiki's start page and the changelog into the template
        .github/templates/README.template.md, where each stands as <!-- include <path> -->, and
        writes the result with the page's settings and pictures to a folder.

    .PARAMETER OutputPath
        The folder the page is written to. It is created if needed.

    .EXAMPLE
        ./.build/New-ProjectPage.ps1 -OutputPath ./gh-pages
#>
[CmdletBinding()]
param (
    [Parameter()]
    [string]$OutputPath = './gh-pages'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Path $PSScriptRoot -Parent
$template = Get-Content -Raw -Path "$root/.github/templates/README.template.md"
$page = [regex]::Replace($template, '<!--\s*include\s+(\S+)\s*-->', {
        param ($match)
        (Get-Content -Raw -Path (Join-Path -Path $root -ChildPath $match.Groups[1].Value)).TrimEnd()
    })
$frontMatter = "---`nlayout: default`ntitle: Notion PowerShell Module`n---`n`n"

$null = New-Item -ItemType Directory -Path "$OutputPath/assets" -Force
Set-Content -Path "$OutputPath/index.md" -Value ($frontMatter + $page) -NoNewline -Encoding utf8NoBOM
Copy-Item -Path "$root/jekyll_config.yml" -Destination "$OutputPath/_config.yml"
Copy-Item -Path "$root/GemFile" -Destination "$OutputPath/Gemfile"
Copy-Item -Path "$root/assets/*" -Destination "$OutputPath/assets/" -Recurse
