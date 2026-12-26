BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Move-NotionPage' {
    BeforeEach {
        Mock Invoke-NotionApiCall -ModuleName Notion {
            [pscustomobject]@{
                object = 'page'; id = 'p1'
                properties = [pscustomobject]@{ title = [pscustomobject]@{ id = 'title'; type = 'title'; title = @() } }
                parent = [pscustomobject]@{ type = 'page_id'; page_id = 'new' }
            }
        }
    }

    It 'Should move a page below another page' {
        $page = Move-NotionPage -PageId 'p1' -ParentPageId 'new'

        $page.GetType().Name | Should -Be 'notion_page'
        $page.parent.page_id | Should -Be 'new'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $uri -eq '/pages/p1/move' -and $method -eq 'POST' -and $body.parent.Count -eq 2 -and
            $body.parent.type -eq 'page_id' -and $body.parent.page_id -eq 'new' -and
            -not $body.ContainsKey('missing_properties')
        }
    }

    It 'Should move a page into a data source' {
        $null = Move-NotionPage -PageId 'p1' -DataSourceId 'ds'

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $body.parent.Count -eq 2 -and $body.parent.type -eq 'data_source_id' -and
            $body.parent.data_source_id -eq 'ds' -and -not $body.ContainsKey('missing_properties')
        }
    }

    It 'Should not add missing properties when told so' {
        $null = Move-NotionPage -PageId 'p1' -DataSourceId 'ds' -OmitMissingProperties

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -ParameterFilter { $body.missing_properties -eq 'omit' }
    }

    It 'Should refuse two parents' {
        { Move-NotionPage -PageId 'p1' -ParentPageId 'a' -DataSourceId 'b' } | Should -Throw '*Parameter set*'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should take ids and pages from the pipeline' {
        $null = 'a', [pscustomobject]@{ id = 'b' } | Move-NotionPage -ParentPageId 'new'

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter { $uri -eq '/pages/a/move' }
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter { $uri -eq '/pages/b/move' }
    }

    It 'Should send nothing with WhatIf' {
        Move-NotionPage -PageId 'p1' -ParentPageId 'new' -WhatIf | Should -BeNullOrEmpty
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should return nothing when the call failed' {
        Mock Invoke-NotionApiCall -ModuleName Notion { $null }

        Move-NotionPage -PageId 'p1' -ParentPageId 'new' | Should -BeNullOrEmpty
    }
}
