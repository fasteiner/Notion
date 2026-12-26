BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope -ModuleName Notion {
    Describe 'Resolve-NotionDataSource' {
        BeforeAll {
            # A command as the callers are, to see that the error comes in its name
            function Test-Caller
            {
                [CmdletBinding()]
                param ($DatabaseId, [switch]$All)
                process { Resolve-NotionDataSource -DatabaseId $DatabaseId -Cmdlet $PSCmdlet -All:$All }
            }
            $one = [pscustomobject]@{ id = 'ds1'; name = 'Tasks' }
            $two = [pscustomobject]@{ id = 'ds2'; name = 'Archive' }
        }

        It 'returns the id of the only data source as text' {
            Mock Invoke-NotionApiCall { [pscustomobject]@{ object = 'database'; data_sources = @($one) } }

            $id = Test-Caller 'db1'

            $id | Should -BeOfType [string]
            $id | Should -Be 'ds1'
            Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Uri -eq '/databases/db1' -and $Method -eq 'GET' -and $APIVersion -eq '2025-09-03'
            }
        }

        It 'returns nothing when there are several, and an error of the caller with all names and ids' {
            Mock Invoke-NotionApiCall { [pscustomobject]@{ object = 'database'; data_sources = @($one, $two) } }

            Test-Caller 'db1' -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

            $problem[0].FullyQualifiedErrorId | Should -Be 'SeveralDataSources,Test-Caller'
            "$problem" | Should -Match 'Tasks \(ds1\), Archive \(ds2\)'
            "$problem" | Should -Match '-DataSourceId'
            { Test-Caller 'db1' -ErrorAction Stop } | Should -Throw '*several data sources*'
        }

        It 'returns all ids in their order with -All' {
            Mock Invoke-NotionApiCall { [pscustomobject]@{ object = 'database'; data_sources = @($one, $two) } }

            Test-Caller 'db1' -All | Should -Be 'ds1', 'ds2'
        }

        It 'says so when there is no data source: <Case>' -ForEach @(
            @{ Case = 'an empty list'; Sources = @() }
            @{ Case = 'no list'; Sources = $null }
        ) {
            Mock Invoke-NotionApiCall { [pscustomobject]@{ object = 'database'; data_sources = $Sources } }

            Test-Caller 'db1' -All -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

            $problem[0].FullyQualifiedErrorId | Should -Be 'NoDataSource,Test-Caller'
        }

        It 'adds no second error when Notion refuses the request' {
            Mock Invoke-NotionApiCall { }

            Test-Caller 'db1' -ErrorVariable problem | Should -BeNullOrEmpty

            $problem | Should -BeNullOrEmpty
        }
    }
}
