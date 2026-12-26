BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope -ModuleName Notion {
    Describe 'Resolve-NotionRelationTarget' {
        BeforeAll {
            # A command as the callers are, to see that the error comes in its name
            function Test-Caller
            {
                [CmdletBinding()]
                param ($Request)
                process { Resolve-NotionRelationTarget -Request $Request -Cmdlet $PSCmdlet }
            }
            function New-Relation ($Target) { @{ relation = $Target + @{ type = 'single_property'; single_property = @{} } } }
        }

        It 'puts the data source in the place of the database, and asks once for each database' {
            Mock Invoke-NotionApiCall { [pscustomobject]@{ data_sources = @([pscustomobject]@{ id = 'ds1'; name = 'Tasks' }) } }
            $request = @{ A = New-Relation @{ database_id = 'db1' }; B = New-Relation @{ database_id = 'db1' } }

            Test-Caller $request | Should -BeTrue

            foreach ($name in 'A', 'B')
            {
                $request[$name].relation.data_source_id | Should -Be 'ds1'
                $request[$name].relation.ContainsKey('database_id') | Should -BeFalse
                $request[$name].relation.type | Should -Be 'single_property'
            }
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly
        }

        It 'asks nothing for other columns, removals and known data sources, whatever their name is' {
            Mock Invoke-NotionApiCall { throw 'not needed' }

            Test-Caller @{ Values = @{ checkbox = @{} }; Old = $null; Count = New-Relation @{ data_source_id = 'ds1' } } | Should -BeTrue
            Test-Caller @{} | Should -BeTrue
        }

        It 'returns false and says what to do when the database has several data sources' {
            Mock Invoke-NotionApiCall {
                if ($Uri -like '/databases/*') { return [pscustomobject]@{ data_sources = @([pscustomobject]@{ id = 'ds1'; name = 'Tasks' }, [pscustomobject]@{ id = 'ds2'; name = 'Archive' }) } }
                [pscustomobject]@{ in_trash = $false }
            }

            Test-Caller @{ A = New-Relation @{ database_id = 'db1' } } -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeFalse

            $problem[-1].FullyQualifiedErrorId | Should -Be 'SeveralDataSources,Test-Caller'
            "$problem" | Should -Match 'ds2'
            "$problem" | Should -Match 'New-NotionRelationDatabaseProperty -DataSourceId'
        }
    }
}
