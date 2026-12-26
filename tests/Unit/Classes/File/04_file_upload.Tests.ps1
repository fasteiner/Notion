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

    It 'Should send name and caption in a block or a property, not as an icon or a cover' {
        $file = [notion_external_file]::new('name', 'text', 'https://example.com/a.png')

        $file.ToRequest().name | Should -Be 'name'
        $file.ToRequest().caption[0].plain_text | Should -Be 'text'
        $file.ToIconRequest() | ConvertTo-Json -Compress | Should -Be '{"type":"external","external":{"url":"https://example.com/a.png"}}'
    }

    It 'Should send a hosted file without its expiry time' {
        [notion_hosted_file]::new('https://example.com/a.png', '2026-12-26T10:00:00Z').ToRequest() | ConvertTo-Json -Compress |
            Should -Be '{"type":"file","file":{"url":"https://example.com/a.png"}}'
    }

    It 'Should keep the id in a <Type> block' -ForEach @(
        @{ Type = 'image' }, @{ Type = 'file' }, @{ Type = 'pdf' }, @{ Type = 'video' }
    ) {
        $class = "notion_${Type}_block" -as [type]
        $class::new([notion_uploaded_file]::new('u1')).$Type.file_upload.id | Should -Be 'u1'
    }

    It 'Should keep id and name in a file property, without the caption' {
        $file = [notion_uploaded_file]::new('u1')
        $file.name = 'report.pdf'
        $file.caption = [rich_text]::ConvertFromObjects('note')

        $sent = [notion_files_page_property]::new(@($file)).ToRequest().files[0]

        $sent.file_upload.id | Should -Be 'u1'
        $sent.name | Should -Be 'report.pdf'
        $sent.PSObject.Properties.Name | Should -Not -Contain 'caption'
    }

    It 'Should send the name in a file block' {
        $file = [notion_uploaded_file]::new('u1')
        $file.name = 'Größe.txt'

        [notion_file_block]::new($file).ToRequest().file.name | Should -Be 'Größe.txt'
    }

    It 'Should not send the name in a <Type> block, which refuses it' -ForEach @(
        @{ Type = 'image' }, @{ Type = 'pdf' }, @{ Type = 'video' }, @{ Type = 'audio' }
    ) {
        $file = [notion_uploaded_file]::new('u1')
        $file.name = 'Größe.txt'
        $class = "notion_${Type}_block" -as [type]

        $sent = $class::new($file).ToRequest().$Type

        $sent.file_upload.id | Should -Be 'u1'
        $sent.PSObject.Properties.Name | Should -Not -Contain 'name'
        $file.name | Should -Be 'Größe.txt'
    }

    It 'Should not send the name in the icon of a callout' {
        # Notion does not take an uploaded file there, only a URL
        $file = [notion_external_file]::new('Größe.png', 'https://example.com/a.png')

        [notion_callout_block]::new('text', $file, 'default').ToRequest().callout.icon | ConvertTo-Json -Compress |
            Should -Be '{"type":"external","external":{"url":"https://example.com/a.png"}}'
    }

    It 'Should be an icon: <Name>' -ForEach @(
        @{ Name = 'object'; Value = { [notion_uploaded_file]::new('u1') } }
        @{ Name = 'hashtable'; Value = { @{ type = 'file_upload'; file_upload = @{ id = 'u1' } } } }
        @{ Name = 'without a type'; Value = { @{ file_upload = @{ id = 'u1' } } } }
    ) {
        [notion_icon]::ConvertFromObject((& $Value)).ToIconRequest().file_upload.id | Should -Be 'u1'
    }

    It 'Should still send an emoji as an icon' {
        [notion_icon]::ConvertFromObject(@{ emoji = '💡' }).ToIconRequest().emoji | Should -Be '💡'
    }

    It 'Should throw for <Name>' -ForEach @(
        @{ Name = 'an unknown type'; Do = { [notion_file]::ConvertFromObject([pscustomobject]@{ type = 'other' }) } }
        @{ Name = 'an uploaded file made from a URL'; Do = { [notion_file]::Create('file_upload', 'n', $null, 'https://example.com', $null) } }
        @{ Name = 'an uploaded file without an id'; Do = { [notion_uploaded_file]::ConvertFromObject([pscustomobject]@{ type = 'file_upload' }) } }
        @{ Name = 'an external file without its field'; Do = { [notion_external_file]::ConvertFromObject([pscustomobject]@{ type = 'external' }) } }
    ) {
        $Do | Should -Throw
    }
}
