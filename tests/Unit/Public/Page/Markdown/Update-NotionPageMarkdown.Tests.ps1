BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Update-NotionPageMarkdown' {
    BeforeEach {
        Mock Invoke-NotionApiCall -ModuleName Notion { [pscustomobject]@{ id = 'p1'; markdown = 'after' } }
    }

    It 'Should replace one text' {
        $null = Update-NotionPageMarkdown -PageId 'p1' -OldText 'open' -NewText 'done' -Confirm:$false

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $change = $body.update_content.content_updates
            $uri -eq '/pages/p1/markdown' -and $method -eq 'PATCH' -and $body.type -eq 'update_content' -and
            $change.Count -eq 1 -and $change[0].old_str -eq 'open' -and $change[0].new_str -eq 'done' -and
            $change[0].replace_all_matches -eq $false -and $body.update_content.allow_deleting_content -eq $false
        }
    }

    It 'Should send a list of changes as JSON, also for one' {
        $null = Update-NotionPageMarkdown -PageId 'p1' -OldText 'a' -NewText '' -ReplaceAll -AllowDeletingContent -Confirm:$false

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $sent = $body | ConvertTo-Json -Depth 20 | ConvertFrom-Json -NoEnumerate
            $sent.update_content.content_updates -is [array] -and
            $sent.update_content.content_updates[0].new_str -eq '' -and
            $sent.update_content.content_updates[0].replace_all_matches -and $sent.update_content.allow_deleting_content
        }
    }

    It 'Should pass on what Notion warns about' {
        Mock Invoke-NotionApiCall -ModuleName Notion {
            [pscustomobject]@{ id = 'p1'; markdown = ''; warnings = @([pscustomobject]@{ message = 'one miss' }, 'plain') }
        }

        $null = Update-NotionPageMarkdown p1 a b -Confirm:$false -WarningVariable warned -WarningAction SilentlyContinue

        $warned.Message | Should -Be 'Notion: one miss', 'Notion: plain'
    }

    It 'Should find text with Windows line endings' {
        $null = Update-NotionPageMarkdown -PageId 'p1' -OldText "a`r`nb" -NewText "c`r`nd" -Confirm:$false

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $change = $body.update_content.content_updates[0]
            $change.old_str -eq "a`nb" -and $change.new_str -eq "c`nd"
        }
    }

    It 'Should send nothing with WhatIf' {
        Update-NotionPageMarkdown -PageId 'p1' -OldText 'a' -NewText 'b' -WhatIf | Should -BeNullOrEmpty
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should return nothing when the call failed' {
        Mock Invoke-NotionApiCall -ModuleName Notion { $null }

        Update-NotionPageMarkdown -PageId 'p1' -OldText 'a' -NewText 'b' -Confirm:$false | Should -BeNullOrEmpty
    }
}
