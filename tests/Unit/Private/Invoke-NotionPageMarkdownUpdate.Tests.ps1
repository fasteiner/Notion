BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Invoke-NotionPageMarkdownUpdate' {
    It 'Should send the operation with its fields and return the page' {
        Mock Invoke-NotionApiCall -ModuleName Notion { [pscustomobject]@{ id = 'p1'; markdown = 'new' } }

        $page = InModuleScope Notion {
            Invoke-NotionPageMarkdownUpdate -PageId 'p1' -Operation replace_content -Argument @{ new_str = 'new' }
        }

        $page.markdown | Should -Be 'new'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $uri -eq '/pages/p1/markdown' -and $method -eq 'PATCH' -and $body.type -eq 'replace_content' -and
            $body.replace_content.new_str -eq 'new' -and $body.markdown_version -eq 'v2'
        }
    }

    It 'Should return nothing when the call failed' {
        Mock Invoke-NotionApiCall -ModuleName Notion { }

        InModuleScope Notion {
            Invoke-NotionPageMarkdownUpdate -PageId 'p1' -Operation replace_content -Argument @{ new_str = 'new' }
        } | Should -BeNullOrEmpty
    }
}
