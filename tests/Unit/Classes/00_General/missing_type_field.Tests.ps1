BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule

    # Text: a value the property could have. Empty: what is sent when the caller clears it.
    $pageTypes = @(
        @{ Type = 'title'; Text = 'Hello'; Empty = '[]' }
        @{ Type = 'rich_text'; Text = 'Hello'; Empty = '[]' }
        @{ Type = 'number'; Text = 5; Empty = 'null' }
        @{ Type = 'checkbox'; Text = $true; Empty = 'false' }
        @{ Type = 'select'; Text = 'High'; Empty = 'null' }
        @{ Type = 'multi_select'; Text = 'High'; Empty = '[]' }
        @{ Type = 'status'; Text = 'Done'; Empty = 'null' }
        @{ Type = 'date'; Text = '2026-09-15'; Empty = 'null' }
        @{ Type = 'people'; Text = 'u1'; Empty = '[]' }
        @{ Type = 'files'; Text = 'https://example.com/a.pdf'; Empty = '[]' }
        @{ Type = 'relation'; Text = 'p1'; Empty = '[]' }
        @{ Type = 'url'; Text = 'https://example.com'; Empty = 'null' }
        @{ Type = 'email'; Text = 'alex@example.com'; Empty = 'null' }
        @{ Type = 'phone_number'; Text = '+1 555 0100'; Empty = 'null' }
        @{ Type = 'place'; Text = 'Vienna'; Empty = 'null' }
    )
}

Describe 'A value whose field has the wrong name' {
    BeforeAll {
        function ConvertTo-Request($Property)
        {
            InModuleScope -ModuleName Notion -Parameters @{ Property = $Property } {
                param ($Property)
                ConvertTo-NotionPageRequest -Properties @{ Column = $Property } -WarningAction SilentlyContinue
            }
        }
    }

    Context 'Page property <Type>' -ForEach $pageTypes {
        It 'throws and names the field that is missing and the one that was given' {
            { ConvertTo-Request @{ type = $Type; value = $Text } } | Should -Throw "*'$Type' is missing*value*"
        }

        It 'throws for a custom object as well' {
            { ConvertTo-Request ([PSCustomObject]@{ type = $Type; value = $Text }) } | Should -Throw "*'$Type' is missing*"
        }

        It 'throws when there is only the type' {
            { ConvertTo-Request @{ type = $Type } } | Should -Throw "*'$Type' is missing*"
        }

        It 'does not send it when it has an id' {
            (ConvertTo-Request @{ id = 'abc'; type = $Type; value = $Text }).Contains('properties') | Should -BeFalse
        }

        It 'is still cleared with $null in the right field' {
            $request = ConvertTo-Request @{ type = $Type; $Type = $null }
            ConvertTo-Json -InputObject $request.properties['Column'].$Type -Compress | Should -Be $Empty
        }

        It 'is still cleared with $null when the type is left out or the value was read from Notion' {
            foreach ($property in @{ $Type = $null }, ('{"id":"abc","type":"' + $Type + '","' + $Type + '":null}' | ConvertFrom-Json))
            {
                $request = ConvertTo-Request $property
                ConvertTo-Json -InputObject $request.properties['Column'].$Type -Compress | Should -Be $Empty
            }
        }
    }

    It 'is not cleared by a key in capitals in a case-sensitive table: <_>' -ForEach '{"Number":5}', '{"type":"number","Number":5}' {
        $property = $_ | ConvertFrom-Json -AsHashtable
        { ConvertTo-Request $property } | Should -Throw "*'number' is missing*Number*"
    }

    Context 'Update-NotionPage' {
        BeforeAll {
            Mock -ModuleName Notion Invoke-NotionApiCall { }
        }

        It 'sends nothing and writes an error' {
            Update-NotionPage -PageId 'p1' -Properties @{ Notes = @{ type = 'rich_text'; text = 'Hello' } } -ErrorVariable problem -ErrorAction SilentlyContinue
            $problem[-1].Exception.Message | Should -BeLike "*was not changed*'rich_text' is missing*text*"
            Should -Invoke -ModuleName Notion Invoke-NotionApiCall -Times 0 -Exactly
        }

        It 'sends nothing for a title without its text' {
            Update-NotionPage -PageId 'p1' -Title @{ type = 'text'; content = 'Hello' } -ErrorVariable problem -ErrorAction SilentlyContinue
            $problem[-1].Exception.Message | Should -BeLike "*was not changed*'text' is missing*content*"
            Should -Invoke -ModuleName Notion Invoke-NotionApiCall -Times 0 -Exactly
        }
    }

    Context 'Rich text' {
        It 'throws for <Type> without its field' -ForEach @(@{ Type = 'text' }, @{ Type = 'mention' }, @{ Type = 'equation' }) {
            { [rich_text]::ConvertFromObject(@{ type = $Type; value = 'x' }) } | Should -Throw "*'$Type' is missing*value*"
        }

        It 'throws for <Type> without <Field>' -ForEach @(@{ Type = 'text'; Field = 'content' }, @{ Type = 'equation'; Field = 'expression' }) {
            { [rich_text]::ConvertFromObject(@{ type = $Type; $Type = @{ value = 'x' } }) } | Should -Throw "*'$Field' is missing*value*"
        }

        It 'reads an empty content' {
            [rich_text]::ConvertFromObject(@{ type = 'text'; text = @{ content = '' } }).text.content | Should -BeExactly ''
        }
    }

    Context 'Block' {
        It 'throws for <_>' -ForEach 'paragraph', 'to_do', 'code', 'image', 'table_row', 'bookmark' {
            { [notion_block]::ConvertFromObject(@{ type = $_; value = 'x' }) } | Should -Throw "*'$_' is missing*value*"
        }

        It 'is kept as unsupported when it has an id, so that it is not sent' {
            $block = [notion_block]::ConvertFromObject(@{ id = 'b1'; type = 'paragraph'; value = 'x' })
            $block.CanBeCreated() | Should -BeFalse
        }

        It 'can still have only a type: <_>' -ForEach 'divider', 'breadcrumb', 'paragraph', 'table_of_contents' {
            [string][notion_block]::ConvertFromObject(@{ object = 'block'; type = $_ }).type | Should -Be $_
        }
    }

    Context 'Text of the block <_>' -ForEach 'paragraph', 'heading_1', 'heading_2', 'heading_3', 'heading_4', 'quote', 'toggle', 'callout', 'to_do', 'bulleted_list_item', 'numbered_list_item', 'code' {
        It 'throws for a new block with the text in a wrong field' {
            { [notion_block]::ConvertFromObject(@{ type = $_; $_ = @{ text = 'x' } }) } | Should -Throw "*'rich_text' is missing*text*"
        }

        It 'can be missing in a new block' {
            [notion_block]::ConvertFromObject(@{ type = $_; $_ = @{ color = 'red' } }).ToRequest().$_.rich_text.Count | Should -Be 0
        }

        It 'is not cleared in Notion by a block without it' {
            foreach ($content in @{ text = 'x' }, @{ color = 'red' }, @{})
            {
                $block = [notion_block]::ConvertFromObject(@{ id = 'b1'; type = $_; $_ = $content })
                $block.ToRequest().PSObject.Properties.Name | Should -Not -Contain $_
            }
        }

        It 'can be cleared on purpose' {
            foreach ($text in @(), $null)
            {
                $block = [notion_block]::ConvertFromObject(@{ id = 'b1'; type = $_; $_ = @{ rich_text = $text } })
                ConvertTo-Json -InputObject $block.ToRequest().$_.rich_text -Compress | Should -Be '[]'
            }
        }
    }

    Context 'Children beside the field of the type' {
        BeforeAll {
            $child = @{ type = 'paragraph'; paragraph = @{ rich_text = @(@{ type = 'text'; text = @{ content = 'Child' } }) } }
        }

        It 'throws, because they would be lost: <_>' -ForEach 'toggle', 'column', 'paragraph' {
            { [notion_block]::ConvertFromObject(@{ type = $_; $_ = @{}; children = @($child) }) } | Should -Throw "*children*field '$_'*"
        }

        It 'accepts an empty list' {
            { [notion_block]::ConvertFromObject(@{ type = 'toggle'; toggle = @{ rich_text = @() }; children = @() }) } | Should -Not -Throw
        }
    }

    Context 'Text from a CSV file' {
        It 'reads the checkbox "<Text>" as <Expected>' -ForEach @(
            @{ Text = 'False'; Expected = $false }, @{ Text = 'false'; Expected = $false }
            @{ Text = 'TRUE'; Expected = $true }, @{ Text = $true; Expected = $true }, @{ Text = $null; Expected = $false }
        ) {
            (ConvertTo-Request @{ checkbox = $Text }).properties['Column'].checkbox | Should -BeExactly $Expected
        }

        It 'refuses the checkbox "<_>"' -ForEach 'no', '0', '', 1 {
            $text = $_
            { ConvertTo-Request @{ checkbox = $text } } | Should -Throw '*not true or false*'
        }

        It 'reads the number "<Text>" as <Expected>' -ForEach @(
            @{ Text = '1.5'; Expected = 1.5 }, @{ Text = '-2'; Expected = -2 }, @{ Text = '1e3'; Expected = 1000 }
            @{ Text = 7; Expected = 7 }, @{ Text = '0'; Expected = 0 }, @{ Text = ''; Expected = $null }, @{ Text = ' '; Expected = $null }
        ) {
            (ConvertTo-Request @{ number = $Text }).properties['Column'].number | Should -Be $Expected
        }

        It 'refuses the number "<_>"' -ForEach '1,5', '1,000', 'abc', $true {
            $text = $_
            { ConvertTo-Request @{ number = $text } } | Should -Throw '*The value of a number is*'
        }
    }

    Context 'Database property' {
        It 'throws for <_>' -ForEach 'select', 'multi_select', 'status', 'number', 'checkbox' {
            { [DatabasePropertiesBase]::ConvertFromObject(@{ type = $_; options = @(@{ name = 'High' }) }) } | Should -Throw "*'$_' is missing*options*"
        }

        It 'is not sent when it has an id' {
            [DatabasePropertiesBase]::ConvertFromObject(@{ id = 'abc'; type = 'select'; options = @() }).CanWrite() | Should -BeFalse
        }

        It 'can still have only a type: <_>' -ForEach 'checkbox', 'select', 'date' {
            [DatabasePropertiesBase]::ConvertFromObject(@{ type = $_; name = 'Column'; description = 'Text' }).type | Should -Be $_
        }
    }
}
