BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'A block with its content in a wrong field' {
    It 'Should be refused: <Type>' -ForEach @(
        @{ Type = 'bookmark'; Field = 'url' }
        @{ Type = 'embed'; Field = 'url' }
        @{ Type = 'equation'; Field = 'expression' }
        @{ Type = 'heading_4'; Field = 'rich_text' }
        @{ Type = 'code'; Field = 'rich_text' }
    ) {
        InModuleScope Notion -Parameters @{ Type = $Type; Field = $Field } {
            param ($Type, $Field)
            { [notion_block]::ConvertFromObject(@{ type = $Type; $Type = @{ link = 'x' } }) } |
                Should -Throw "The field '$Field' is missing. Given instead: link.*"
        }
    }

    It 'Should still accept a bookmark as <Name>' -ForEach @(
        @{ Name = 'a text'; Content = 'https://example.com' }
        @{ Name = 'an object'; Content = @{ url = 'https://example.com'; caption = @() } }
    ) {
        InModuleScope Notion -Parameters @{ Content = $Content } {
            param ($Content)
            [notion_block]::ConvertFromObject(@{ type = 'bookmark'; bookmark = $Content }).bookmark.url | Should -Be 'https://example.com'
        }
    }

    It 'Should only warn about a field of another text block' {
        InModuleScope Notion {
            $output = & { $null = [notion_block]::ConvertFromObject(@{ type = 'code'; code = @{ color = 'red' } }) } 3>&1
            "$output" | Should -BeLike "*'code.color'*ignored*"
        }
    }

    It 'Should be read when it comes from Notion' {
        InModuleScope Notion {
            [notion_block]::ConvertFromObject(@{ id = 'b1'; type = 'bookmark'; bookmark = @{ caption = @() } }) | Should -BeOfType 'notion_bookmark_block'
        }
    }

    It 'Should stay readable when Notion says that it is unsupported' {
        InModuleScope Notion {
            [notion_block]::ConvertFromObject(@{ id = 'b1'; type = 'unsupported'; unsupported = @{ block_type = 'x' } }) | Should -BeOfType 'notion_unsupported_block'
        }
    }

    It 'Should be found for every class with text' {
        InModuleScope Notion {
            foreach ($type in [Enum]::GetNames([notion_blocktype]))
            {
                $class = [notion_block]::GetBlockClass($type)
                if ($class -and $class.GetProperty($type) -and $class.GetProperty($type).PropertyType.GetProperty('rich_text'))
                {
                    { [notion_block]::ConvertFromObject(@{ id = 'b1'; type = $type; $type = @{ color = 'red' } }) } | Should -Not -Throw
                    [notion_block]::ConvertFromObject(@{ id = 'b1'; type = $type; $type = @{ color = 'red' } }) | Should -BeOfType 'notion_unsupported_block' -Because $type
                }
            }
        }
    }
}
