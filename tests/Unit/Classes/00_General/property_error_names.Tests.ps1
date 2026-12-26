BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'An error in one of several properties' {
    It 'Should name the property of a page and show how to write it: <Name>' -ForEach @(
        @{ Name = 'a plain value'; Value = 5; Message = "*property 'Hours'*@{ number = 5 }*" }
        @{ Name = 'a wrong field'; Value = @{ type = 'number'; value = 5 }; Message = "*property 'Hours'*'number' is missing*" }
        @{ Name = 'an entry without an id'; Value = @{ relation = @(@{ page_id = 'a' }) }; Message = "*property 'Hours'*needs an id*" }
        @{ Name = 'too many entries'; Value = @{ relation = @(1..101 | ForEach-Object { "$_" }) }; Message = "*property 'Hours'*at most 100*" }
    ) {
        InModuleScope Notion -Parameters @{ Value = $Value; Message = $Message } {
            param ($Value, $Message)
            { ConvertTo-NotionPageRequest -Properties @{ Name = @{ title = 'A' }; Hours = $Value } } | Should -Throw $Message
        }
    }

    It 'Should name a property that was set later' {
        InModuleScope Notion {
            $properties = [notion_pageproperties]::ConvertFromObject(@{ Hours = @{ number = 1 } })
            $properties['Hours'] = 5
            { $properties.ToRequest() } | Should -Throw "*property 'Hours'*"
        }
    }

    It 'Should name the property of a database: <Name>' -ForEach @(
        @{ Name = 'a plain value'; Value = 'number'; Message = "*property 'Hours'*New-NotionDatabaseProperty*" }
        @{ Name = 'a wrong field'; Value = @{ number = @{ formats = 'euro' } }; Message = "*property 'Hours'*'format' is missing*" }
    ) {
        InModuleScope Notion -Parameters @{ Value = $Value; Message = $Message } {
            param ($Value, $Message)
            { [notion_databaseproperties]::ConvertFromObject(@{ Name = @{ title = @{} }; Hours = $Value }) } | Should -Throw $Message
            $properties = [notion_databaseproperties]::new()
            $properties['Hours'] = $Value
            { $properties.ToRequest() } | Should -Throw $Message
            { $properties.GetSkipped() } | Should -Throw $Message
        }
    }

    It 'Should say what is wrong with the value of a property without a name, too' {
        InModuleScope Notion {
            { [notion_pageproperties]::ConvertFromObject(@{ '' = 5 }) } | Should -Throw "*The value is not a page property*"
        }
    }

    It 'Should keep the cause, and name the property only once' {
        InModuleScope Notion {
            $problem = $null
            try { [notion_pageproperties]::ConvertFromObject(@{ Hours = 5 }) } catch { $problem = $_.Exception }
            [regex]::Matches($problem.Message, 'Hours').Count | Should -Be 1
            $problem.GetBaseException().Message | Should -BeLike 'The value is not a page property*'
        }
    }
}
