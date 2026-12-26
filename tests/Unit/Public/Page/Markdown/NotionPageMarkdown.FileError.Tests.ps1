<#
    A file that cannot be read must never empty a page: Notion takes a missing text as "delete everything".
    Pester hides this error, so each case runs with Invoke-NotionTestScript.
#>
BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe '<Command> with a file that cannot be used' -ForEach @(
    @{ Command = 'Set-NotionPageMarkdown' }
    @{ Command = 'Add-NotionPageMarkdown' }
) {
    BeforeAll {
        Start-NotionTestServer
        $empty = (Join-Path -Path $TestDrive -ChildPath 'empty.md')
        [System.IO.File]::WriteAllText($empty, '')
        $good = (Join-Path -Path $TestDrive -ChildPath 'good.md')
        [System.IO.File]::WriteAllText($good, '# New')
        $paths = @{ missing = (Join-Path -Path $TestDrive -ChildPath 'missing.md'); empty = $empty; folder = "$TestDrive" }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        1..2 | ForEach-Object { Add-NotionTestResponse -Body @{ object = 'page_markdown'; id = 'p1'; markdown = 'after' } }
    }

    It 'Should send nothing for a <File> file (<Preference>)' -ForEach @(
        foreach ($file in 'missing', 'empty', 'folder')
        {
            foreach ($preference in 'Continue', 'SilentlyContinue') { @{ File = $file; Preference = $preference } }
        }
    ) {
        $failure = Invoke-NotionTestScript "$Command -PageId p1 -Path '$($paths[$File])' -Confirm:`$false -ErrorAction $Preference"
        Get-NotionTestRequest | Should -BeNullOrEmpty
        $failure | Should -Not -BeNullOrEmpty

        $null = Invoke-NotionTestScript "'p1', 'p2' | $Command -Path '$($paths[$File])' -Confirm:`$false -ErrorAction $Preference"
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should send nothing when the file is locked or may not be read' {
        InModuleScope Notion { Mock Read-NotionMarkdownFile { [System.IO.File]::ReadAllText('/no/such/file') } }

        $null = Invoke-NotionTestScript "$Command -PageId p1 -Path '$good' -Confirm:`$false"

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should send a file that can be read' {
        $null = Invoke-NotionTestScript "$Command -PageId p1 -Path '$good' -Confirm:`$false"

        (Get-NotionTestRequest).Text | Should -Match '# New'
    }
}

Describe 'Set-NotionPageMarkdown' {
    It 'Should say how to empty a page when the file is empty' {
        $empty = (Join-Path -Path $TestDrive -ChildPath 'empty.md')
        [System.IO.File]::WriteAllText($empty, '')

        { Set-NotionPageMarkdown -PageId p1 -Path $empty -Confirm:$false } | Should -Throw '*-Clear*'
    }
}
