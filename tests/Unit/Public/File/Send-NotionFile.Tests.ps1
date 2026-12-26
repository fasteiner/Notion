BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Send-NotionFile' {
    BeforeEach {
        $file = Join-Path $TestDrive 'report.txt'
        Set-Content -LiteralPath $file -Value 'content' -NoNewline
        Mock Invoke-NotionApiCall -ModuleName Notion {
            [pscustomobject]@{
                object = 'file_upload'; id = 'u1'; upload_url = 'https://evil.example/v1/file_uploads/u1/send'
                status = if ($uri -match '/(send|complete)$') { 'uploaded' } else { 'pending' }
            }
        }
    }

    It 'Should create the upload, send the file and return a file object' {
        $result = Send-NotionFile -Path $file

        $result.GetType().Name | Should -Be 'notion_uploaded_file'
        $result.type | Should -Be 'file_upload'
        $result.file_upload.id | Should -Be 'u1'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 2 -Exactly
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $uri -eq '/file_uploads' -and $method -eq 'POST' -and $body.mode -eq 'single_part' -and
            $body.filename -eq 'report.txt' -and -not $body.ContainsKey('content_type')
        }
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $uri -eq '/file_uploads/u1/send' -and $method -eq 'POST' -and $Form.Count -eq 1
        }
    }

    It 'Should send the content of a file that may only be read, and leave no copy' {
        $global:notionTestSent = [System.Collections.Generic.List[string]]::new()
        Mock Invoke-NotionApiCall -ModuleName Notion -ParameterFilter { $uri -like '*/send' } {
            $global:notionTestSent.Add($Form.file.FullName)
            $global:notionTestSent.Add([System.IO.File]::ReadAllText($Form.file.FullName))
            [pscustomobject]@{ id = 'u1'; status = 'uploaded' }
        }
        Set-ItemProperty -LiteralPath $file -Name IsReadOnly -Value $true
        try { $null = Send-NotionFile -Path $file }
        finally { Set-ItemProperty -LiteralPath $file -Name IsReadOnly -Value $false }
        $sent = $notionTestSent
        Remove-Variable -Name notionTestSent -Scope Global

        $sent[1] | Should -Be 'content'
        $sent[0] | Should -Not -Be $file
        $sent[0] | Should -Not -Exist
    }

    It 'Should say why a file cannot be opened' {
        $locked = [System.IO.File]::Open($file, 'Open', 'Read', 'None')
        try
        {
            { Send-NotionFile -Path $file -ErrorAction Stop } | Should -Throw -ErrorId 'FileNotReadable,Send-NotionFile'
        }
        finally { $locked.Dispose() }
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should follow a symbolic link' -Skip:$IsWindows {
        $target = Join-Path $TestDrive 'target.bin'
        $stream = [System.IO.File]::Create($target)
        $stream.SetLength(21MB)
        $stream.Dispose()
        $link = Join-Path $TestDrive 'link.bin'
        $null = New-Item -ItemType SymbolicLink -Path $link -Target $target -Force

        $null = Send-NotionFile -Path $link -ErrorAction SilentlyContinue

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $body.number_of_parts -eq 3 -and $body.filename -eq 'link.bin'
        }
    }

    It 'Should send <Size> bytes in <Parts> part(s)' -ForEach @(
        @{ Size = 20MB; Parts = 1 }
        @{ Size = 30MB; Parts = 3 }
    ) {
        $sized = Join-Path $TestDrive "$Size.bin"
        $stream = [System.IO.File]::Create($sized)
        $stream.SetLength($Size)
        $stream.Dispose()

        (Send-NotionFile -Path $sized).file_upload.id | Should -Be 'u1'

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times $Parts -Exactly -ParameterFilter { $uri -like '*/send' }
        Remove-Item -LiteralPath $sized
    }

    It 'Should pass its result to Get-NotionFileUpload' {
        $null = Send-NotionFile -Path $file | Get-NotionFileUpload

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter { $uri -eq '/file_uploads/u1' }
    }

    It 'Should return the name with its umlauts' {
        $umlauts = Join-Path $TestDrive 'Größe.txt'
        Set-Content -LiteralPath $umlauts -Value 'x'

        (Send-NotionFile -Path $umlauts).name | Should -Be 'Größe.txt'
        (Send-NotionFile -Path $umlauts -Name 'Übersicht.txt').name | Should -Be 'Übersicht.txt'
    }

    It 'Should never use an address from the answer' {
        $null = Send-NotionFile -Path $file

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly -ParameterFilter { $uri -match 'evil' }
    }

    It 'Should send only the name, or the one given, and the type' {
        $null = Send-NotionFile -Path $file -Name 'Other.pdf' -ContentType 'application/pdf'

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
            $body.filename -eq 'Other.pdf' -and $body.content_type -eq 'application/pdf'
        }
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly -ParameterFilter {
            ($body | ConvertTo-Json) -match [regex]::Escape((Split-Path $file))
        }
    }

    It 'Should take the path literally' {
        $odd = Join-Path $TestDrive 'a [1].txt'
        [System.IO.File]::WriteAllText($odd, 'x')

        (Send-NotionFile -Path $odd).file_upload.id | Should -Be 'u1'
        Send-NotionFile -Path (Join-Path $TestDrive '*.txt') -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It 'Should refuse <Name> before anything is sent' -ForEach @(
        @{ Name = 'an empty file'; Make = { New-Item (Join-Path $TestDrive 'empty.txt') -Force } }
        @{ Name = 'a folder'; Make = { New-Item (Join-Path $TestDrive 'folder') -ItemType Directory -Force } }
        @{ Name = 'a file that does not exist'; Make = { [pscustomobject]@{ FullName = Join-Path $TestDrive 'none.txt' } } }
    ) {
        { Send-NotionFile -Path (& $Make).FullName -ErrorAction Stop } | Should -Throw -ErrorId 'NoFileToUpload,Send-NotionFile'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should upload every file from the pipeline, also after a bad one' {
        $second = Join-Path $TestDrive 'second.txt'
        Set-Content -LiteralPath $second -Value 'x'

        $results = @((Get-Item $file), (Join-Path $TestDrive 'none.txt'), $second | Send-NotionFile -ErrorAction SilentlyContinue)

        $results.Count | Should -Be 2
    }

    It 'Should send nothing with WhatIf' {
        Send-NotionFile -Path $file -WhatIf | Should -BeNullOrEmpty
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should not send the file when the upload was not created' {
        Mock Invoke-NotionApiCall -ModuleName Notion { $null }

        Send-NotionFile -Path $file | Should -BeNullOrEmpty
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly
    }

    It 'Should say so when the file was not sent' {
        Mock Invoke-NotionApiCall -ModuleName Notion { if ($uri -eq '/file_uploads') { [pscustomobject]@{ id = 'u1'; status = 'pending' } } }

        { Send-NotionFile -Path $file -ErrorAction Stop } | Should -Throw -ErrorId 'UploadNotCompleted,Send-NotionFile'
    }

    Context 'A file larger than 20 MB' {
        BeforeEach {
            $large = Join-Path $TestDrive 'large.bin'
            $stream = [System.IO.File]::Create($large)
            $stream.SetLength(21MB)
            foreach ($part in 0..2)
            {
                $null = $stream.Seek($part * 10MB, 'Begin')
                $stream.WriteByte($part + 1)
            }
            $stream.Dispose()
            $before = @(Get-ChildItem ([System.IO.Path]::GetTempPath()) -Filter 'tmp*.tmp').Count
            $global:notionTestParts = [System.Collections.Generic.List[object]]::new()
            Mock Invoke-NotionApiCall -ModuleName Notion -ParameterFilter { $uri -like '*/send' } {
                $bytes = [System.IO.File]::ReadAllBytes($Form.file.FullName)
                $global:notionTestParts.Add(@($Form.part_number, $bytes.Length, $bytes[0]))
                [pscustomobject]@{ id = 'u1'; status = 'pending' }
            }
        }
        AfterEach { Remove-Variable -Name notionTestParts -Scope Global }

        It 'Should send it in parts and complete the upload' {
            (Send-NotionFile -Path $large).file_upload.id | Should -Be 'u1'

            $notionTestParts.Count | Should -Be 3
            $notionTestParts[0] | Should -Be '1', 10MB, 1
            $notionTestParts[1] | Should -Be '2', 10MB, 2
            $notionTestParts[2] | Should -Be '3', 1MB, 3
            Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter {
                $uri -eq '/file_uploads' -and $body.mode -eq 'multi_part' -and $body.number_of_parts -eq 3
            }
            Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter { $uri -eq '/file_uploads/u1/complete' }
            @(Get-ChildItem ([System.IO.Path]::GetTempPath()) -Filter 'tmp*.tmp').Count | Should -Be $before
        }

        It 'Should stop at a part that fails, without completing' {
            Mock Invoke-NotionApiCall -ModuleName Notion -ParameterFilter { $uri -like '*/send' } {
                if ($Form.part_number -ne '2') { [pscustomobject]@{ id = 'u1'; status = 'pending' } }
            }

            { Send-NotionFile -Path $large -ErrorAction Stop } | Should -Throw -ErrorId 'UploadNotCompleted,Send-NotionFile'

            Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 2 -Exactly -ParameterFilter { $uri -like '*/send' }
            Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly -ParameterFilter { $uri -like '*/complete' }
            @(Get-ChildItem ([System.IO.Path]::GetTempPath()) -Filter 'tmp*.tmp').Count | Should -Be $before
        }
    }
}
