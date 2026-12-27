<#
    A file that cannot be read must end the command before anything is sent. A file with only spaces and line breaks
    would empty the page: Notion takes it for an empty text.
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
        $blank = (Join-Path -Path $TestDrive -ChildPath 'blank.md')
        [System.IO.File]::WriteAllText($blank, " `r`n`t`n  ")
        $good = (Join-Path -Path $TestDrive -ChildPath 'good.md')
        [System.IO.File]::WriteAllText($good, '# New')
        $paths = @{ missing = (Join-Path -Path $TestDrive -ChildPath 'missing.md'); empty = $empty; blank = $blank; folder = "$TestDrive" }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        1..4 | ForEach-Object { Add-NotionTestResponse -Body @{ object = 'page_markdown'; id = 'p1'; markdown = 'after' } }
    }

    It 'Should send nothing for a <File> file (<Preference>)' -ForEach @(
        foreach ($file in 'missing', 'empty', 'blank', 'folder')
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
    BeforeAll { Start-NotionTestServer }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should not empty a page with a text of only spaces and line breaks (<_>)' -ForEach 'Continue', 'SilentlyContinue' {
        Add-NotionTestResponse -Body @{ object = 'page_markdown'; id = 'p1'; markdown = '' }

        $failure = Invoke-NotionTestScript "Set-NotionPageMarkdown -PageId p1 -Markdown `" ``r``n`" -Confirm:`$false -ErrorAction $_"

        Get-NotionTestRequest | Should -BeNullOrEmpty
        "$failure" | Should -Match '-Clear'
    }

    It 'Should say how to empty a page when the file is empty' {
        $empty = (Join-Path -Path $TestDrive -ChildPath 'empty.md')
        [System.IO.File]::WriteAllText($empty, '')

        { Set-NotionPageMarkdown -PageId p1 -Path $empty -Confirm:$false } | Should -Throw '*-Clear*'
    }
}
