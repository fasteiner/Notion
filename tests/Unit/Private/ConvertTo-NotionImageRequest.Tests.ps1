BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'ConvertTo-NotionImageRequest' {
    It 'Should convert <Name>' -ForEach @(
        @{ Name = 'an emoji'; Arguments = @{ Value = 'x' }; Json = '{"type":"emoji","emoji":"x"}' }
        @{ Name = 'the URL of an icon'; Arguments = @{ Value = 'https://e.com/a.png' }; Json = '{"type":"external","external":{"url":"https://e.com/a.png"}}' }
        @{ Name = 'the URL of a cover'; Arguments = @{ Value = 'https://e.com/a.png'; Cover = $true }; Json = '{"type":"external","external":{"url":"https://e.com/a.png"}}' }
    ) {
        InModuleScope Notion -Parameters @{ Arguments = $Arguments; Json = $Json } {
            $request = ConvertTo-NotionImageRequest @Arguments | ConvertTo-Json -Depth 5 -EnumsAsStrings | ConvertFrom-Json -AsHashtable
            $expected = $Json | ConvertFrom-Json -AsHashtable
            $request.Keys | Sort-Object | Should -Be ($expected.Keys | Sort-Object)
            $request.type | Should -Be $expected.type
            $request.emoji | Should -Be $expected.emoji
            $request.external.url | Should -Be $expected.external.url
        }
    }

    It 'Should send an uploaded file without its name (cover: <Cover>)' -ForEach @(@{ Cover = $true }, @{ Cover = $false }) {
        InModuleScope Notion -Parameters @{ Cover = $Cover } {
            $file = [notion_uploaded_file]::new('u1')
            $file.name = 'house.png'

            ConvertTo-NotionImageRequest -Value $file -Cover:$Cover | ConvertTo-Json -Compress |
                Should -Be '{"type":"file_upload","file_upload":{"id":"u1"}}'
        }
    }

    It 'Should keep null, which removes the image' {
        InModuleScope Notion { ConvertTo-NotionImageRequest -Value $null | Should -BeNullOrEmpty }
    }

    It 'Should throw for an image of an unknown type that was read' {
        InModuleScope Notion {
            $image = [notion_external_file]::new('https://e.com/a.png') | Add-Member -MemberType ScriptProperty -Name type -Value { 'unsupported' } -Force -PassThru
            { ConvertTo-NotionImageRequest -Value $image } | Should -Throw
            { ConvertTo-NotionImageRequest -Value $image -Cover } | Should -Throw
        }
    }

    It 'Should throw for what is no image' {
        InModuleScope Notion {
            { ConvertTo-NotionImageRequest -Value @{ type = 'not_known_yet' } 2>$null } | Should -Throw
            { ConvertTo-NotionImageRequest -Value @{ type = 'not_known_yet' } -Cover 2>$null } | Should -Throw
        }
    }
}
