BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Get-NotionPageMarkdown' {
    BeforeEach {
        Mock Invoke-NotionApiCall -ModuleName Notion {
            [pscustomobject]@{ object = 'page_markdown'; id = 'p1'; markdown = "# Über`n"; truncated = $false }
        }
    }

    It 'Should read the page as Notion-flavored Markdown' {
        $result = Get-NotionPageMarkdown -PageId 'p1'

        $result.GetType().Name | Should -Be 'notion_page_markdown'
        $result.markdown | Should -Be "# Über`n"
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $uri -eq '/pages/p1/markdown' -and $method -eq 'GET' -and
            $QueryParameter.markdown_version -eq 'v2' -and -not $QueryParameter.ContainsKey('include_transcript')
        }
    }

    It 'Should ask for transcripts' {
        $null = Get-NotionPageMarkdown -PageId 'p1' -IncludeTranscript

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -ParameterFilter { $QueryParameter.include_transcript -eq 'true' }
    }

    It 'Should take ids and objects with an id from the pipeline' {
        $null = 'a', [pscustomobject]@{ id = 'b' } | Get-NotionPageMarkdown

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter { $uri -eq '/pages/a/markdown' }
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter { $uri -eq '/pages/b/markdown' }
    }

    It 'Should write the file unchanged and return nothing' {
        $file = Join-Path $TestDrive 'with [brackets].md'

        Get-NotionPageMarkdown -PageId 'p1' -OutFile $file | Should -BeNullOrEmpty

        [System.IO.File]::ReadAllBytes($file) | Should -Be ([System.Text.Encoding]::UTF8.GetBytes("# Über`n"))
    }

    It 'Should return the result as well with PassThru' {
        (Get-NotionPageMarkdown -PageId 'p1' -OutFile (Join-Path $TestDrive 'p.md') -PassThru).id | Should -Be 'p1'
    }

    It 'Should warn when Notion left out blocks' {
        Mock Invoke-NotionApiCall -ModuleName Notion {
            [pscustomobject]@{ id = 'p1'; markdown = ''; truncated = $true; unknown_block_ids = @('x', 'y') }
        }

        $result = Get-NotionPageMarkdown -PageId 'p1' -WarningVariable warned -WarningAction SilentlyContinue

        "$warned" | Should -Match '2 block'
        $result.unknown_block_ids | Should -Be 'x', 'y'
    }

    It 'Should return nothing and leave the file alone when the call failed' {
        Mock Invoke-NotionApiCall -ModuleName Notion { $null }
        $file = Join-Path $TestDrive 'kept.md'
        Set-Content -LiteralPath $file -Value 'before'

        Get-NotionPageMarkdown -PageId 'p1' -OutFile $file -PassThru | Should -BeNullOrEmpty

        Get-Content -LiteralPath $file | Should -Be 'before'
    }
}
