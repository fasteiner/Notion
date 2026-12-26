BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Send-NotionFilePart' {
    BeforeEach {
        $global:notionTestParts = [System.Collections.Generic.List[object]]::new()
        Mock Invoke-NotionApiCall -ModuleName Notion {
            $global:notionTestParts.Add(@($Form.part_number, [System.IO.File]::ReadAllText($Form.file.FullName), $Form.file.FullName))
            [pscustomobject]@{ id = 'u1'; status = 'pending' }
        }
        $stream = [System.IO.MemoryStream]::new([System.Text.Encoding]::ASCII.GetBytes('abcdefg'))
    }
    AfterEach {
        $stream.Dispose()
        Remove-Variable -Name notionTestParts -Scope Global
    }

    It 'Should send the parts in order and return the last answer' {
        $answer = InModuleScope Notion -Parameters @{ stream = $stream } {
            Send-NotionFilePart -Source $stream -Name 'a.txt' -Uri '/file_uploads/u1/send' -PartSize 3 -Count 3
        }

        $answer.status | Should -Be 'pending'
        @($notionTestParts | ForEach-Object { $_[0] }) | Should -Be '1', '2', '3'
        @($notionTestParts | ForEach-Object { $_[1] }) | Should -Be 'abc', 'def', 'g'
        @($notionTestParts | ForEach-Object { $_[2] }) | Should -Not -Exist
    }

    It 'Should not number a single part' {
        $null = InModuleScope Notion -Parameters @{ stream = $stream } {
            Send-NotionFilePart -Source $stream -Name 'a.txt' -Uri '/file_uploads/u1/send' -PartSize 20 -Count 1
        }

        $notionTestParts.Count | Should -Be 1
        $notionTestParts[0][0] | Should -BeNullOrEmpty
    }

    It 'Should stop at a part that fails and return nothing' {
        Mock Invoke-NotionApiCall -ModuleName Notion { }

        InModuleScope Notion -Parameters @{ stream = $stream } {
            Send-NotionFilePart -Source $stream -Name 'a.txt' -Uri '/file_uploads/u1/send' -PartSize 3 -Count 3
        } | Should -BeNullOrEmpty

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly
    }
}
