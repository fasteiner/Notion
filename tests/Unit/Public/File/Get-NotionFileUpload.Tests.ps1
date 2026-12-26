BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Get-NotionFileUpload' {
    BeforeEach {
        Mock Invoke-NotionApiCall -ModuleName Notion {
            [pscustomobject]@{
                object = 'file_upload'; id = 'u1'; status = 'uploaded'; filename = 'a.txt'; content_type = 'text/plain'
                content_length = 7; created_time = '2026-12-26T10:00:00.000Z'; expiry_time = $null
            }
        }
    }

    It 'Should list the uploads' {
        $upload = Get-NotionFileUpload

        $upload.GetType().Name | Should -Be 'notion_file_upload'
        $upload.status | Should -Be 'uploaded'
        $upload.content_length | Should -Be 7
        $upload.expiry_time | Should -BeNullOrEmpty
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $uri -eq '/file_uploads' -and $method -eq 'GET' -and -not $first
        }
    }

    It 'Should filter and limit the list' {
        $null = Get-NotionFileUpload -Status Pending -First 5

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $uri -eq '/file_uploads?status=pending' -and $first -eq 5
        }
    }

    It 'Should return one upload by its id, also from the pipeline' {
        $null = 'a' | Get-NotionFileUpload
        $null = [pscustomobject]@{ id = 'b' } | Get-NotionFileUpload

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter { $uri -eq '/file_uploads/a' }
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter { $uri -eq '/file_uploads/b' }
    }

    It 'Should return nothing for an empty list or a failed call' {
        Mock Invoke-NotionApiCall -ModuleName Notion { }

        Get-NotionFileUpload | Should -BeNullOrEmpty
    }
}
