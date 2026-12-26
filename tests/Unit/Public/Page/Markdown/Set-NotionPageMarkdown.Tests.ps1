BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Set-NotionPageMarkdown' {
    BeforeEach {
        Mock Invoke-NotionApiCall -ModuleName Notion { [pscustomobject]@{ id = 'p1'; markdown = 'after' } }
    }

    It 'Should replace the whole content' {
        (Set-NotionPageMarkdown -PageId 'p1' -Markdown '# New' -Confirm:$false).markdown | Should -Be 'after'

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $uri -eq '/pages/p1/markdown' -and $method -eq 'PATCH' -and $body.type -eq 'replace_content' -and
            $body.replace_content.new_str -eq '# New' -and $body.replace_content.allow_deleting_content -eq $false
        }
    }

    It 'Should write a file' {
        $file = Join-Path $TestDrive 'page.md'
        [System.IO.File]::WriteAllText($file, "Grüße`r`n- a")

        $null = Set-NotionPageMarkdown -PageId 'p1' -Path $file -AllowDeletingContent -Confirm:$false

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $body.replace_content.new_str -eq "Grüße`n- a" -and $body.replace_content.allow_deleting_content
        }
    }

    It 'Should not empty a page by accident: <Name>' -ForEach @(
        @{ Name = 'nothing'; Given = { @{ Markdown = $null } } }
        @{ Name = 'an empty text'; Given = { @{ Markdown = '' } } }
        @{ Name = 'an empty file'; Given = { $f = Join-Path $TestDrive 'empty.md'; [System.IO.File]::WriteAllText($f, ''); @{ Path = $f } } }
    ) {
        $content = & $Given
        { Set-NotionPageMarkdown -PageId 'p1' @content -Confirm:$false -ErrorAction Stop } | Should -Throw
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should empty a page when told so' {
        $null = Set-NotionPageMarkdown -PageId 'p1' -Clear -Confirm:$false

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $body.replace_content.new_str -eq '' -and $body.replace_content.ContainsKey('new_str')
        }
    }

    It 'Should not empty a page with -Clear:$false, also if errors are ignored: <_>' -ForEach @('Stop', 'SilentlyContinue') {
        { Set-NotionPageMarkdown -PageId 'p1' -Clear:$false -Confirm:$false -ErrorAction $_ } | Should -Throw '*Clear*'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should copy a page: the given id wins over the one from the pipeline' {
        InModuleScope Notion { [notion_page_markdown]::new('source', 'text') } |
            Set-NotionPageMarkdown -PageId 'target' -Confirm:$false

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $uri -eq '/pages/target/markdown' -and $body.replace_content.new_str -eq 'text'
        }
    }

    It 'Should stop at a folder' {
        { Set-NotionPageMarkdown -PageId 'p1' -Path $TestDrive -Confirm:$false } | Should -Throw '*does not exist*'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should send nothing with WhatIf' {
        Set-NotionPageMarkdown -PageId 'p1' -Markdown 'x' -WhatIf | Should -BeNullOrEmpty
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should ask before it replaces' {
        (Get-Command Set-NotionPageMarkdown).ScriptBlock.Attributes.Where({ $_ -is [System.Management.Automation.CmdletBindingAttribute] }).ConfirmImpact |
            Should -Be 'High'
    }

    It 'Should return nothing when the call failed' {
        Mock Invoke-NotionApiCall -ModuleName Notion { $null }

        Set-NotionPageMarkdown -PageId 'p1' -Markdown 'x' -Confirm:$false | Should -BeNullOrEmpty
    }
}
