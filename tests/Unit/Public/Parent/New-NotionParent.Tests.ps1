BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionParent' {
    It 'Should make a parent of the type <_>' -ForEach 'page_id', 'database_id', 'block_id' {
        $parent = New-NotionParent -Type $_ -Id 'x1'

        $parent | Should -BeOfType "notion_$($_ -replace '_id$')_parent"
        $parent | ConvertTo-Json -Compress -EnumsAsStrings | ConvertFrom-Json -AsHashtable | ForEach-Object { $_['type'] } | Should -Be $_
        $parent.$_ | Should -Be 'x1'
    }

    It 'Should make a workspace parent, which has no id' {
        $parent = New-NotionParent -Type workspace

        $parent | Should -BeOfType 'notion_workspace_parent'
        $parent.workspace | Should -BeTrue
    }

    It 'Should say that the id is missing' {
        { New-NotionParent -Type page_id } | Should -Throw -ErrorId 'IdMissing,New-NotionParent'
        { New-NotionParent -Type page_id -Id '' } | Should -Throw
    }
}
