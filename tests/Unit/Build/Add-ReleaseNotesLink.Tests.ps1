Describe 'Add-ReleaseNotesLink' {
    BeforeAll {
        Import-Module Configuration -ErrorAction Stop
        . "$PSScriptRoot/../../../.build/Add-ReleaseNotesLink.ps1"
        $uri = 'https://github.com/fasteiner/Notion/releases'
        $path = Join-Path $TestDrive 'Test.psd1'
        function New-TestManifest([string]$Notes)
        {
            Set-Content -Path $path -Value "@{ ModuleVersion = '1.0.0'; PrivateData = @{ PSData = @{ ReleaseNotes = '$($Notes.Replace("'", "''"))' } } }"
        }
        function Get-TestNotes { (Import-PowerShellDataFile -Path $path).PrivateData.PSData.ReleaseNotes }
    }

    It 'Should put the link in front of short notes and keep them' {
        New-TestManifest "### Added`n`n- It's `$new"
        Add-ReleaseNotesLink -ManifestPath $path -Uri $uri
        Get-TestNotes | Should -Be "Complete release notes: $uri`n`n### Added`n`n- It's `$new"
    }

    It 'Should end notes that were cut off after a whole line' {
        New-TestManifest (((1..2000 | ForEach-Object { "- line $_" }) -join "`n").Substring(0, 10000))
        Add-ReleaseNotesLink -ManifestPath $path -Uri $uri
        $notes = Get-TestNotes
        $notes.Length | Should -BeLessOrEqual 10000
        $notes.Length | Should -BeGreaterThan 9900
        $lines = $notes -split "`n"
        $lines[0] | Should -Be "Complete release notes: $uri"
        $lines[-1] | Should -Be '(shortened)'
        $last = [int]($lines[-3] -replace '\D')
        $lines[2..($lines.Count - 3)] | Should -Be @(1..$last | ForEach-Object { "- line $_" })
    }

    It 'Should not add the link twice' {
        New-TestManifest 'Notes'
        Add-ReleaseNotesLink -ManifestPath $path -Uri $uri
        Add-ReleaseNotesLink -ManifestPath $path -Uri $uri
        Get-TestNotes | Should -Be "Complete release notes: $uri`n`nNotes"
    }
}
