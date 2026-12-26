BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Read-NotionMarkdownFile' {
    It 'Should return the content as UTF-8, also from a path with square brackets' {
        $file = Join-Path $TestDrive 'a [1].md'
        [System.IO.File]::WriteAllText($file, "Grüße 😀`n")

        InModuleScope Notion -Parameters @{ file = $file } { Read-NotionMarkdownFile -Path $file } | Should -Be "Grüße 😀`n"
    }

    It 'Should throw for <Name>' -ForEach @(
        @{ Name = 'a missing file'; File = 'none.md'; Id = 'MarkdownFileNotFound' }
        @{ Name = 'a folder'; File = '.'; Id = 'MarkdownFileNotFound' }
        @{ Name = 'an empty file'; File = 'empty.md'; Id = 'MarkdownFileEmpty' }
    ) {
        [System.IO.File]::WriteAllText((Join-Path $TestDrive 'empty.md'), '')

        { InModuleScope Notion -Parameters @{ file = Join-Path $TestDrive $File } { Read-NotionMarkdownFile -Path $file } } |
            Should -Throw -ErrorId "$Id,Read-NotionMarkdownFile"
    }
}
