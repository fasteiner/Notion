BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionRelationDatabaseProperty' {
    It 'Should make a relation from the database alone' {
        $property = New-NotionRelationDatabaseProperty -DatabaseId 'd1'

        $property | Should -BeOfType 'notion_relation_database_property'
        $sent = $property.ToRequest() | ConvertTo-Json -Depth 9 -EnumsAsStrings | ConvertFrom-Json
        $sent.relation.database_id | Should -Be 'd1'
        $sent.relation.type | Should -Be 'single_property'
        $sent.relation.single_property | ConvertTo-Json -Compress | Should -Be '{}'
    }

    It 'Should make a relation that both databases show' {
        $property = New-NotionRelationDatabaseProperty -DatabaseId 'd1' -RelationType dual_property -SyncedPropertyId 'abc' -SyncedPropertyName 'Tasks'

        $sent = $property.ToRequest() | ConvertTo-Json -Depth 9 -EnumsAsStrings | ConvertFrom-Json
        $sent.relation.type | Should -Be 'dual_property'
        $sent.relation.dual_property.synced_property_id | Should -Be 'abc'
        $sent.relation.dual_property.synced_property_name | Should -Be 'Tasks'
    }

    It 'Should use dual_property when a matching property is given' {
        $sent = (New-NotionRelationDatabaseProperty -DatabaseId 'd1' -SyncedPropertyName 'Tasks').ToRequest()

        "$($sent.relation.type)" | Should -Be 'dual_property'
        $sent.relation.dual_property.synced_property_name | Should -Be 'Tasks'
        { New-NotionRelationDatabaseProperty -DatabaseId 'd1' -RelationType single_property -SyncedPropertyName 'Tasks' } |
            Should -Throw -ErrorId 'SyncedPropertyNeedsDual,New-NotionRelationDatabaseProperty'
    }

    It 'Should take a piped database' {
        $database = InModuleScope Notion { $database = [notion_database]::new(); $database.id = 'd7'; $database }

        ($database | New-NotionRelationDatabaseProperty).relation.database_id | Should -Be 'd7'
    }
}
