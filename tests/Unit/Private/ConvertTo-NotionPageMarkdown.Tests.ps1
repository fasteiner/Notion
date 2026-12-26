BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'ConvertTo-NotionPageMarkdown' {
    It 'Should return the class, without a warning for a whole page' {
        $page = InModuleScope Notion {
            ConvertTo-NotionPageMarkdown -Response ([pscustomobject]@{ id = 'p1'; markdown = '# Title' }) -WarningVariable script:warned
            $script:warned | Should -BeNullOrEmpty
        }

        $page.GetType().Name | Should -Be 'notion_page_markdown'
        $page.markdown | Should -Be '# Title'
    }

    It 'Should write what Notion changed as a warning' {
        $warned = InModuleScope Notion {
            $answer = [pscustomobject]@{ id = 'p1'; markdown = 'a'; warnings = @([pscustomobject]@{ message = 'color ignored' }) }
            ConvertTo-NotionPageMarkdown -Response $answer 3>&1 | Where-Object { $_ -is [System.Management.Automation.WarningRecord] }
        }

        "$warned" | Should -Match 'color ignored'
    }

    It 'Should return nothing for a failed call' {
        InModuleScope Notion { ConvertTo-NotionPageMarkdown -Response $null } | Should -BeNullOrEmpty
    }
}
