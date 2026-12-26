BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope -ModuleName Notion {
    Describe 'Register-NotionReadRelation' {
        It 'lets the data source of a relation win: <_>' -ForEach 'database', 'data_source' {
            $object = ConvertTo-NotionObject @{ object = $_; id = 'x'; properties = @{
                    Rel = @{ type = 'relation'; relation = @{ database_id = 'db1'; data_source_id = 'ds1'; type = 'single_property'; single_property = @{} } }
                }
            }
            $object.properties.ToRequest()['Rel'].relation.database_id | Should -Be 'db1'

            $result = $object | Register-NotionReadRelation

            [object]::ReferenceEquals($result, $object) | Should -BeTrue
            $result.properties.ToRequest()['Rel'].relation.data_source_id | Should -Be 'ds1'
        }

        It 'passes other objects through' {
            $page = [notion_page]::new()

            [object]::ReferenceEquals(($page | Register-NotionReadRelation), $page) | Should -BeTrue
            (Get-Item $PSScriptRoot), $null | Register-NotionReadRelation | Should -HaveCount 2
        }
    }
}
