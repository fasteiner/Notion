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
            $uri -eq '/pages/p1/markdown?markdown_version=v2' -and $method -eq 'GET'
        }
    }

    It 'Should ask for transcripts' {
        $null = Get-NotionPageMarkdown -PageId 'p1' -IncludeTranscript

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -ParameterFilter { $uri -eq '/pages/p1/markdown?markdown_version=v2&include_transcript=true' }
    }

    It 'Should take ids and objects with an id from the pipeline' {
        $null = 'a', [pscustomobject]@{ id = 'b' } | Get-NotionPageMarkdown

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter { $uri -like '/pages/a/markdown*' }
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter { $uri -like '/pages/b/markdown*' }
    }

    It 'Should write the file unchanged and return nothing' {
        $file = Join-Path $TestDrive 'with [brackets].md'

        Get-NotionPageMarkdown -PageId 'p1' -OutFile $file | Should -BeNullOrEmpty

        [System.IO.File]::ReadAllBytes($file) | Should -Be ([System.Text.Encoding]::UTF8.GetBytes("# Über`n"))
    }

    It 'Should return the result as well with PassThru' {
        (Get-NotionPageMarkdown -PageId 'p1' -OutFile (Join-Path $TestDrive 'p.md') -PassThru).id | Should -Be 'p1'
    }

    It 'Should warn when the page is not complete: <Name>' -ForEach @(
        @{ Name = 'truncated'; Answer = @{ id = 'p1'; markdown = ''; truncated = $true } }
        @{ Name = 'unknown ids'; Answer = @{ id = 'p1'; markdown = ''; unknown_block_ids = @('x', 'y') } }
        @{ Name = 'a type without Markdown'; Answer = @{ id = 'p1'; markdown = 'a <unknown url="u" alt="bookmark"/>' } }
    ) {
        $given = [pscustomobject]$Answer
        Mock Invoke-NotionApiCall -ModuleName Notion { $given }.GetNewClosure()

        $null = Get-NotionPageMarkdown -PageId 'p1' -WarningVariable warned -WarningAction SilentlyContinue

        "$warned" | Should -Match 'not the whole page'
    }

    It 'Should not write two pages into one file' {
        $file = Join-Path $TestDrive 'one.md'

        { 'a', 'b' | Get-NotionPageMarkdown -OutFile $file -ErrorAction Stop } |
            Should -Throw -ErrorId 'OutFileUsedTwice,Get-NotionPageMarkdown'

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly
    }

    It 'Should write the next page when the one before could not be read' {
        $file = Join-Path $TestDrive 'second.md'
        Mock Invoke-NotionApiCall -ModuleName Notion {
            if ($uri -like '/pages/b/*') { [pscustomobject]@{ id = 'b'; markdown = 'second' } }
        }

        'a', 'b' | Get-NotionPageMarkdown -OutFile $file -ErrorAction Stop

        Get-Content -LiteralPath $file | Should -Be 'second'
    }

    It 'Should write each page into its own file' {
        [pscustomobject]@{ id = 'a' }, [pscustomobject]@{ id = 'b' } |
            Get-NotionPageMarkdown -OutFile { Join-Path $TestDrive "own-$($_.id).md" }

        (Get-ChildItem $TestDrive -Filter 'own-*.md').Name | Should -Be 'own-a.md', 'own-b.md'
    }

    It 'Should return nothing and leave the file alone when the call failed' {
        Mock Invoke-NotionApiCall -ModuleName Notion { $null }
        $file = Join-Path $TestDrive 'kept.md'
        Set-Content -LiteralPath $file -Value 'before'

        Get-NotionPageMarkdown -PageId 'p1' -OutFile $file -PassThru | Should -BeNullOrEmpty

        Get-Content -LiteralPath $file | Should -Be 'before'
    }
}
