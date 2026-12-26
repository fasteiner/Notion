<#
    The workflows publish with the built-in token of GitHub Actions. It may write only in the jobs that
    have to, and never in the ones that build or test.
#>
Describe 'The workflows' {
    BeforeDiscovery {
        $cases = (Get-ChildItem -Path "$PSScriptRoot/../../.github/workflows" -File).ForEach({ @{ Name = $_.Name; Path = $_.FullName } })
    }

    It 'Should need no secret but the key of the Gallery: <Name>' -ForEach $cases {
        $secrets = [regex]::Matches((Get-Content -Raw -Path $Path), 'secrets\.(\w+)').ForEach({ $_.Groups[1].Value })

        $secrets | Where-Object { $_ -notin 'PSGALLERY_API_KEY', 'GITHUB_TOKEN' } | Should -BeNullOrEmpty
    }

    It 'Should not let the tests and the package write' {
        $text = Get-Content -Raw -Path "$PSScriptRoot/../../.github/workflows/publish.yml"

        ($text -split '(?m)^  publish:')[0] | Should -Not -Match ':\s*write\b'
        Get-Content -Raw -Path "$PSScriptRoot/../../.github/workflows/pr.yaml" | Should -Not -Match ':\s*write\b'
    }

    It 'Should update the changelog after a release from main' {
        $changelog = ((Get-Content -Raw -Path "$PSScriptRoot/../../.github/workflows/publish.yml") -split '(?m)^  changelog:')[1]

        $changelog | Should -Match 'needs: publish'
        $changelog | Should -Match "github\.ref == 'refs/heads/main'"
        $changelog | Should -Match 'update-changelog-on-release\.yml'
        Get-Content -Raw -Path "$PSScriptRoot/../../.github/workflows/update-changelog-on-release.yml" | Should -Match 'workflow_call:'
    }
}
