BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Files in requests' {
    It 'Should read an uploaded file and send only its id' {
        $file = [notion_file]::ConvertFromObject(('{"type":"file_upload","file_upload":{"id":"u1"}}' | ConvertFrom-Json))

        $file.GetType().Name | Should -Be 'notion_uploaded_file'
        $file.ToRequest() | ConvertTo-Json -Compress | Should -Be '{"type":"file_upload","file_upload":{"id":"u1"}}'
    }

    It 'Should send an external file without name and caption' {
        [notion_external_file]::new('name', 'caption', 'https://example.com/a.png').ToRequest() | ConvertTo-Json -Compress |
            Should -Be '{"type":"external","external":{"url":"https://example.com/a.png"}}'
    }

    It 'Should send a hosted file without its expiry time' {
        [notion_hosted_file]::new('https://example.com/a.png', '2026-12-26T10:00:00Z').ToRequest() | ConvertTo-Json -Compress |
            Should -Be '{"type":"file","file":{"url":"https://example.com/a.png"}}'
    }

    It 'Should put an uploaded file into an image block' {
        [notion_image_block]::new([notion_uploaded_file]::new('u1')).image.file_upload.id | Should -Be 'u1'
    }

    It 'Should throw for <Name>' -ForEach @(
        @{ Name = 'an unknown type'; Do = { [notion_file]::ConvertFromObject([pscustomobject]@{ type = 'other' }) } }
        @{ Name = 'an uploaded file made from a URL'; Do = { [notion_file]::Create('file_upload', 'n', $null, 'https://example.com', $null) } }
        @{ Name = 'an external file without its field'; Do = { [notion_external_file]::ConvertFromObject([pscustomobject]@{ type = 'external' }) } }
    ) {
        $Do | Should -Throw
    }
}
