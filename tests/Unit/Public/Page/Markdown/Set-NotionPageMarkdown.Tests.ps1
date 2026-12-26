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

    It 'Should write a file, an empty one too' {
        $file = Join-Path $TestDrive 'empty.md'
        [System.IO.File]::WriteAllText($file, '')

        $null = Set-NotionPageMarkdown -PageId 'p1' -Path $file -AllowDeletingContent -Confirm:$false

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $body.replace_content.new_str -eq '' -and $body.replace_content.allow_deleting_content
        }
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
