BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Add-NotionPageMarkdown' {
    BeforeEach {
        Mock Invoke-NotionApiCall -ModuleName Notion { [pscustomobject]@{ id = 'p1'; markdown = 'after' } }
    }

    It 'Should append by default' {
        (Add-NotionPageMarkdown -PageId 'p1' -Markdown "## A`n- b").markdown | Should -Be 'after'

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $uri -eq '/pages/p1/markdown' -and $method -eq 'PATCH' -and $body.type -eq 'insert_content' -and
            $body.markdown_version -eq 'v2' -and $body.insert_content.content -eq "## A`n- b" -and
            $body.insert_content.position.type -eq 'end' -and -not $body.insert_content.position.ContainsKey('anchor')
        }
    }

    It 'Should insert <Position> as <Type>' -ForEach @(
        @{ Position = 'Start'; Type = 'start'; More = @{} }
        @{ Position = 'After'; Type = 'after_content'; More = @{ Anchor = '## Next' } }
        @{ Position = 'Before'; Type = 'before_content'; More = @{ Anchor = '## Next' } }
    ) {
        $null = Add-NotionPageMarkdown -PageId 'p1' -Markdown 'x' -Position $Position @More

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $body.insert_content.position.type -eq $Type -and $body.insert_content.position.anchor -eq $More.Anchor
        }
    }

    It 'Should refuse <Name> before anything is sent' -ForEach @(
        @{ Name = 'a position without its anchor'; Given = @{ Position = 'After' } }
        @{ Name = 'an anchor without its position'; Given = @{ Anchor = '## Next' } }
    ) {
        { Add-NotionPageMarkdown -PageId 'p1' -Markdown 'x' @Given } |
            Should -Throw -ErrorId 'AnchorDoesNotFitPosition,Add-NotionPageMarkdown'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should insert a file, its path taken literally' {
        $file = Join-Path $TestDrive 'notes [1].md'
        [System.IO.File]::WriteAllText($file, "Grüße`r`n")

        $null = Add-NotionPageMarkdown -PageId 'p1' -Path $file

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -ParameterFilter { $body.insert_content.content -eq "Grüße`n" }
    }

    It 'Should stop at a file that does not exist' {
        { Add-NotionPageMarkdown -PageId 'p1' -Path (Join-Path $TestDrive 'none.md') } | Should -Throw '*does not exist*'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should send nothing with WhatIf' {
        Add-NotionPageMarkdown -PageId 'p1' -Markdown 'x' -WhatIf | Should -BeNullOrEmpty
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should refuse an empty file' {
        $file = Join-Path $TestDrive 'empty.md'
        [System.IO.File]::WriteAllText($file, '')

        { Add-NotionPageMarkdown -PageId 'p1' -Path $file } | Should -Throw -ErrorId 'MarkdownFileEmpty,Read-NotionMarkdownFile'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should return nothing when the call failed' {
        Mock Invoke-NotionApiCall -ModuleName Notion { $null }

        Add-NotionPageMarkdown -PageId 'p1' -Markdown 'x' | Should -BeNullOrEmpty
    }
}
