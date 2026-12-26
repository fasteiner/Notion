<#
    A definition that fails must never reach Update-NotionDatabase or Update-NotionDataSource as $null: that removes the
    property with all of its values.

    Pester hides this error, so each case runs with Invoke-NotionTestScript.
#>
BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule

    # Direct: PowerShell itself refuses the value of a parameter. That ends only the innermost statement, and no command
    # can change it: within if, $( ) or a function, the hashtable goes on with $null.
    $definitions = @(
        @{ Name = 'an empty formula'; Code = 'New-NotionDatabaseProperty -Type formula -Expression $unset' }
        @{ Name = 'a formula without its expression'; Code = 'New-NotionDatabaseProperty -Type formula' }
        @{ Name = 'an empty formula, own command'; Code = 'New-NotionFormulaDatabaseProperty -Expression $unset'; Direct = $true }
        @{ Name = 'a parameter of another type'; Code = 'New-NotionDatabaseProperty -Type checkbox -Format euro' }
        @{ Name = 'an id for two options'; Code = 'New-NotionDatabaseProperty -Type select -Name A, B -Id 1' }
        @{ Name = 'an id for two options, select'; Code = 'New-NotionSelectDatabaseProperty -Name A, B -Id 1' }
        @{ Name = 'an id for two options, multi-select'; Code = 'New-NotionMultiSelectDatabaseProperty -Name A, B -Id 1' }
        @{ Name = 'an id for two options, status'; Code = 'New-NotionStatusDatabaseProperty -Name A, B -Id 1' }
        @{ Name = 'an option without a name'; Code = 'New-NotionDatabaseProperty -Type select -Name A, @{ color = "red" }, B' }
        @{ Name = 'an option without a name, select'; Code = 'New-NotionSelectDatabaseProperty -Name A, @{ color = "red" }, B' }
        @{ Name = 'an option without a name, multi-select'; Code = 'New-NotionMultiSelectDatabaseProperty -Name A, @{ color = "red" }, B' }
        @{ Name = 'an option without a name, status'; Code = 'New-NotionStatusDatabaseProperty -Name A, @{ color = "red" }, B' }
        @{ Name = 'an option with an unknown color, select'; Code = 'New-NotionSelectDatabaseProperty -Name @{ name = "A"; color = "grey" }' }
        @{ Name = 'an option with an unknown color, multi-select'; Code = 'New-NotionMultiSelectDatabaseProperty -Name @{ name = "A"; color = "grey" }' }
        @{ Name = 'an option with an unknown color, status'; Code = 'New-NotionStatusDatabaseProperty -Name @{ name = "A"; color = "grey" }' }
        @{ Name = 'null in the list of options'; Code = 'New-NotionSelectDatabaseProperty -Name A, $null' }
        @{ Name = 'an unknown color for all options'; Code = 'New-NotionSelectDatabaseProperty -Name A -Color grey'; Direct = $true }
        @{ Name = 'a relation that cannot have a matching property'; Code = 'New-NotionDatabaseProperty -Type relation -DatabaseId d2 -RelationType single_property -SyncedPropertyName B' }
        @{ Name = 'a relation that cannot have a matching property, own command'; Code = 'New-NotionRelationDatabaseProperty -DatabaseId d2 -RelationType single_property -SyncedPropertyId B' }
        @{ Name = 'a relation to nothing'; Code = 'New-NotionDatabaseProperty -Type relation -DatabaseId $unset' }
        @{ Name = 'a relation to nothing, own command'; Code = 'New-NotionRelationDatabaseProperty -DatabaseId $unset'; Direct = $true }
        @{ Name = 'a relation to a piped null'; Code = '($null | New-NotionRelationDatabaseProperty)' }
        @{ Name = 'a relation to a database that was not found'; Code = '(Get-NotionDatabase -DatabaseId wrong | New-NotionRelationDatabaseProperty)'; NotFound = $true }
        @{ Name = 'a relation to a data source that was not found'; Code = '(Get-NotionDataSource -DataSourceId wrong | New-NotionRelationDatabaseProperty)'; NotFound = $true }
        @{ Name = 'an option without a name, among given groups'; Code = 'New-NotionStatusDatabaseProperty -Group Complete -Name A, @{ color = "red" }' }
        @{ Name = 'an incomplete rollup'; Code = 'New-NotionDatabaseProperty -Type rollup -RelationPropertyName $unset -RollupPropertyName A -Function sum' }
        @{ Name = 'a rollup without its parameters'; Code = 'New-NotionDatabaseProperty -Type rollup' }
        @{ Name = 'an incomplete rollup, own command'; Code = 'New-NotionRollupDatabaseProperty -RelationPropertyName $unset -RollupPropertyName A -Function sum'; Direct = $true }
        @{ Name = 'a number format that does not exist'; Code = 'New-NotionDatabaseProperty -Type number -Format bananas'; Direct = $true }
        @{ Name = 'a type that does not exist'; Code = 'New-NotionDatabaseProperty -Type bananas'; Direct = $true }
    )
    $spellings = [ordered]@{
        'directly'                     = '{0}'
        'in parentheses'               = '({0})'
        'with -ErrorAction'            = '{0} -ErrorAction SilentlyContinue'
        'within if'                    = 'if ($true) {{ {0} }}'
        'within $( )'                  = '$({0})'
        'within a function'            = '(Get-Definition)'
        'within if, with -ErrorAction' = 'if ($true) {{ {0} -ErrorAction SilentlyContinue }}'
    }
    $cases = foreach ($spelling in $spellings.Keys)
    {
        foreach ($definition in $definitions)
        {
            $nested = $spelling -match 'within'
            if (($nested -and $definition.Direct) -or ($spelling -match 'ErrorAction' -and $definition.Code -match '^\(')) { continue }
            foreach ($preference in 'Continue', 'SilentlyContinue')
            {
                foreach ($command in 'Update-NotionDatabase -DatabaseId d1', 'Update-NotionDataSource -DataSourceId s1')
                {
                    $definition + @{
                        Preference = $preference
                        Spelling   = $spelling
                        Value      = $spellings[$spelling] -f $definition.Code
                        Command    = $command
                    }
                }
            }
        }
    }
}

Describe 'Changing properties with a definition that failed' {
    BeforeAll {
        Start-NotionTestServer
        $response = @{ object = 'database'; id = 'd1'; parent = @{ type = 'page_id'; page_id = 'p1' }; properties = @{ Name = @{ id = 'title'; name = 'Name'; type = 'title'; title = @{} } } }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should send no change for <Name>, <Spelling> (<Command>, <Preference>)' -ForEach $cases {
        if ($NotFound) { Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find database' }
        Add-NotionTestResponse -Body $response

        $null = Invoke-NotionTestScript "`$ErrorActionPreference = '$Preference'; function Get-Definition { $Code }; $Command -Properties @{ Total = $Value } -Confirm:`$false"

        (Get-NotionTestRequest).Where({ $_.Method -eq 'PATCH' }).Text | Should -BeNullOrEmpty
    }

    It 'Should still send a definition that is right' {
        Add-NotionTestResponse -Body $response

        $null = Invoke-NotionTestScript 'Update-NotionDatabase -DatabaseId d1 -Properties @{ Total = New-NotionDatabaseProperty -Type formula -Expression "1" } -Confirm:$false'

        (Get-NotionTestRequest).Body.properties.Total.formula.expression | Should -Be '1'
    }
}
