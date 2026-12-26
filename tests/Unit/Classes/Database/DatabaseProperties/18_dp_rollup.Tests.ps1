# Import the module containing the notion_last_edited_time_database_property class
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    # Get the project path by going up 4 levels from the test file
    $projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path

    <#
        If the QA tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    Write-Debug "ProjectName: $ProjectName"
    $global:moduleName = $ProjectName

    # Remove any previously loaded module to ensure clean test
    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    # Import the module under test
    $mut = Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop -PassThru
}

InModuleScope -ModuleName $global:moduleName {
    Describe "notion_rollup_database_property Tests" {

        Context "Constructor Tests" {

            It "Should create default instance successfully" {
                $instance = [notion_rollup_database_property]::new()
                $instance | Should -BeOfType [DatabasePropertiesBase]
                $instance.type | Should -BeOfType [notion_database_property_type]
                $instance.type | Should -Be "rollup"
                $instance.rollup | Should -BeOfType [notion_rollup_database_property_structure]
                $instance.rollup.function | Should -BeNullOrEmpty
            }

            It "Should create instance with relation, property and function" {
                $instance = [notion_rollup_database_property]::new("Tasks", "Estimate", "sum")
                $instance.type | Should -Be "rollup"
                $instance.rollup.relation_property_name | Should -Be "Tasks"
                $instance.rollup.rollup_property_name | Should -Be "Estimate"
                $instance.rollup.function | Should -Be "sum"
            }

            It "Should refuse a function that does not exist" {
                { [notion_rollup_database_property]::new("Tasks", "Estimate", "no_function") } | Should -Throw
            }
        }

        Context "ConvertFromObject Tests" {

            It "Should read the definition of the API" {
                # the example of https://developers.notion.com/reference/property-object#rollup
                $answer = @'
{ "Estimated total": { "id": "%5E%7Cy%3C", "name": "Estimated total", "type": "rollup", "rollup": {
    "relation_property_id": "Y]<y", "relation_property_name": "Tasks",
    "rollup_property_id": "~nPg", "rollup_property_name": "Estimate", "function": "sum" } } }
'@ | ConvertFrom-Json
                $property = ([notion_databaseproperties]::ConvertFromObject($answer))["Estimated total"]
                $property | Should -BeOfType [notion_rollup_database_property]
                $property.name | Should -Be "Estimated total"
                $property.rollup.relation_property_id | Should -Be "Y]<y"
                $property.rollup.relation_property_name | Should -Be "Tasks"
                $property.rollup.rollup_property_id | Should -Be "~nPg"
                $property.rollup.rollup_property_name | Should -Be "Estimate"
                $property.rollup.function | Should -Be "sum"
            }

            It "Should keep a function the module does not know yet" {
                $value = @{ type = "rollup"; rollup = @{ function = "new_function"; relation_property_name = "Tasks"; rollup_property_name = "Estimate" } }
                [notion_rollup_database_property]::ConvertFromObject($value).rollup.function | Should -Be "new_function"
            }
        }
    }
}
