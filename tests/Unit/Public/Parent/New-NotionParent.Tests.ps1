BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionParent' {
    It 'Should make a parent of the type <Type>' -ForEach @(
        @{ Type = 'database_id' }
        @{ Type = 'page_id' }
        @{ Type = 'block_id' }
    ) {
        $parent = New-NotionParent -Type $Type -Id 'abc'

        $parent | Should -BeOfType 'notion_parent'
        $sent = $parent | ConvertTo-Json -EnumsAsStrings | ConvertFrom-Json
        $sent.type | Should -Be $Type
        $sent.$Type | Should -Be 'abc'
    }

    It 'Should make the workspace the parent, without an ID' {
        $sent = New-NotionParent -Type workspace | ConvertTo-Json -EnumsAsStrings | ConvertFrom-Json

        $sent.type | Should -Be 'workspace'
        $sent.workspace | Should -BeTrue
    }

    It 'Should say that the ID is missing for <_>, instead of making a parent Notion refuses' -ForEach 'database_id', 'page_id', 'block_id' {
        { New-NotionParent -Type $_ } | Should -Throw -ErrorId 'ParentIdMissing,New-NotionParent'
    }
}
