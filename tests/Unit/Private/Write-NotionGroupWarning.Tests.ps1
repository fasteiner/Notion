BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Write-NotionGroupWarning' {
    BeforeAll {
        function Get-Warning
        {
            param ([string]$Key, [string]$Wanted, [string]$Actual)
            InModuleScope Notion -Parameters @{ Key = $Key; Wanted = $Wanted; Actual = $Actual } {
                $given = @{ $Key = @{ type = 'status'; name = 'New name'; status = @{ options = @(@{ name = 'A'; group = $Wanted }, @{ name = 'B' }) } }; Other = @{ type = 'date'; date = @{} } }
                $json = '{"id":"d1","parent":{"type":"page_id","page_id":"p1"},"properties":{"New name":{"id":"x1","name":"New name","type":"status","status":{"options":[{"id":"1","name":"A"},{"id":"2","name":"B"}],"groups":[{"id":"g","name":"' + $Actual + '","option_ids":["1","2"]}]}}}}'
                Write-NotionGroupWarning -Property ([notion_databaseproperties]::ConvertFromObject($given)) -Database ([notion_database]::ConvertFromObject(($json | ConvertFrom-Json))) -WarningVariable warning -WarningAction SilentlyContinue
                "$warning"
            }
        }
    }

    It 'Should warn with the property and the option, found by <Case>' -ForEach @(
        @{ Case = 'its name'; Key = 'New name' }
        @{ Case = 'its new name'; Key = 'Old name' }
        @{ Case = 'its ID'; Key = 'x1' }
    ) {
        Get-Warning -Key $Key -Wanted 'Doing' -Actual 'To-do' | Should -Match "'$Key'.*A \(from Doing to To-do\)$"
    }

    It 'Should write nothing when the group is the same' {
        Get-Warning -Key 'New name' -Wanted 'Doing' -Actual 'Doing' | Should -BeNullOrEmpty
    }
}
