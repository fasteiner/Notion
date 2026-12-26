<#
    A definition that fails must never reach Update-NotionDatabase or Update-NotionDataSource as $null: that removes the
    property with all of its values.

    Pester runs a test within try, and there every error ends the whole statement. A script without try goes on after
    some errors, so each case runs in a pipeline of its own, as in a script.
#>
BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule

    $definitions = @(
        @{ Name = 'an empty formula'; Code = 'New-NotionDatabaseProperty -Type formula -Expression $unset' }
        @{ Name = 'a formula without its expression'; Code = 'New-NotionDatabaseProperty -Type formula' }
        @{ Name = 'an empty formula, own command'; Code = 'New-NotionFormulaDatabaseProperty -Expression $unset' }
        @{ Name = 'an id for two options'; Code = 'New-NotionDatabaseProperty -Type select -Name A, B -Id 1' }
        @{ Name = 'an id for two options, own command'; Code = 'New-NotionStatusDatabaseProperty -Name A, B -Id 1' }
        @{ Name = 'an option without a name'; Code = 'New-NotionDatabaseProperty -Type select -Name A, @{ color = "red" }, B -ErrorAction SilentlyContinue' }
        @{ Name = 'an option without a name, select'; Code = 'New-NotionSelectDatabaseProperty -Name A, @{ color = "red" }, B -ErrorAction SilentlyContinue' }
        @{ Name = 'an option without a name, multi-select'; Code = '"A", @{ color = "red" }, "B" | New-NotionMultiSelectDatabaseProperty -ErrorAction SilentlyContinue' }
        @{ Name = 'an option without a name, status'; Code = 'New-NotionStatusDatabaseProperty -Name A, @{ color = "red" }, B -ErrorAction SilentlyContinue' }
        @{ Name = 'a relation that cannot have a matching property'; Code = 'New-NotionDatabaseProperty -Type relation -DatabaseId d2 -RelationType single_property -SyncedPropertyName B' }
        @{ Name = 'a relation to nothing'; Code = 'New-NotionDatabaseProperty -Type relation -DatabaseId $unset' }
        @{ Name = 'a relation to a piped null'; Code = '$null | New-NotionRelationDatabaseProperty' }
        @{ Name = 'a relation to a database that was not found'; Code = 'Get-NotionDatabase -DatabaseId wrong | New-NotionRelationDatabaseProperty'; NotFound = $true }
        @{ Name = 'a relation to a data source that was not found'; Code = 'Get-NotionDataSource -DataSourceId wrong | New-NotionRelationDatabaseProperty'; NotFound = $true }
        @{ Name = 'a group that does not exist'; Code = 'New-NotionDatabaseProperty -Type status -Name A -Group bananas' }
        @{ Name = 'an incomplete rollup'; Code = 'New-NotionDatabaseProperty -Type rollup -RelationPropertyName $unset -RollupPropertyName A -Function sum' }
        @{ Name = 'a number format that does not exist'; Code = 'New-NotionDatabaseProperty -Type number -Format bananas' }
        @{ Name = 'a type that does not exist'; Code = 'New-NotionDatabaseProperty -Type bananas' }
    )
    $cases = foreach ($preference in 'Continue', 'SilentlyContinue')
    {
        foreach ($definition in $definitions)
        {
            $definition + @{ Preference = $preference; Command = 'Update-NotionDatabase -DatabaseId d1' }
            $definition + @{ Preference = $preference; Command = 'Update-NotionDataSource -DataSourceId s1' }
        }
    }
}

Describe 'Changing properties with a definition that failed' {
    BeforeAll {
        Start-NotionTestServer
        $response = @{ object = 'database'; id = 'd1'; parent = @{ type = 'page_id'; page_id = 'p1' }; properties = @{ Name = @{ id = 'title'; name = 'Name'; type = 'title'; title = @{} } } }

        function Invoke-AsScript
        {
            param ([string]$Code)

            $shell = [powershell]::Create('CurrentRunspace')
            $null = $shell.AddScript($Code)
            try { $null = $shell.Invoke() } catch { $null = $_ } finally { $shell.Dispose() }
        }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should send no change for <Name> (<Command>, <Preference>)' -ForEach $cases {
        if ($NotFound) { Add-NotionTestError -Status 404 -Code 'object_not_found' -Message 'Could not find database' }
        Add-NotionTestResponse -Body $response

        Invoke-AsScript "`$ErrorActionPreference = '$Preference'; $Command -Properties @{ Total = $Code } -Confirm:`$false"

        (Get-NotionTestRequest).Where({ $_.Method -eq 'PATCH' }).Text | Should -BeNullOrEmpty
    }

    It 'Should still send a definition that is right' {
        Add-NotionTestResponse -Body $response

        Invoke-AsScript 'Update-NotionDatabase -DatabaseId d1 -Properties @{ Total = New-NotionDatabaseProperty -Type formula -Expression "1" } -Confirm:$false'

        (Get-NotionTestRequest).Body.properties.Total.formula.expression | Should -Be '1'
    }
}
