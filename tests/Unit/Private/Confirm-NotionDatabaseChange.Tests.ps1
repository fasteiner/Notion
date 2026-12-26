BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope -ModuleName Notion {
    Describe 'Confirm-NotionDatabaseChange' {
        BeforeAll {
            # A command as the callers are, to see that questions and errors come in its name
            function Test-Caller
            {
                [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
                param ([hashtable]$Body = @{}, [hashtable]$Properties = @{}, [hashtable]$Answer = @{})
                process
                {
                    $converted = [notion_databaseproperties]::ConvertFromObject($Properties)
                    Confirm-NotionDatabaseChange -Cmdlet $PSCmdlet -Kind 'data source' -Id 'ds1' -Body $Body -Property $converted -Request $converted.ToRequest() -Answer $Answer
                }
            }
        }

        It 'returns the body with the properties' {
            $body = Test-Caller -Body @{ title = @() } -Properties @{ Done = @{ checkbox = @{} } }

            $body.Keys | Sort-Object | Should -Be 'properties', 'title'
            $body.properties['Done'].ContainsKey('checkbox') | Should -BeTrue
        }

        It 'leaves out only the property whose removal was declined' {
            Mock Confirm-NotionHighImpact { $Target -notmatch 'Keep' }

            $body = Test-Caller -Properties @{ Keep = $null; Old = $null }

            $body.properties.Keys | Should -Be 'Old'
            Should -Invoke Confirm-NotionHighImpact -Times 1 -Exactly -ParameterFilter { $Target -eq "Property 'Old' of data source ds1" }
        }

        It 'returns nothing when <Case> is declined' -ForEach @(
            @{ Case = 'the only removal'; Body = @{}; Properties = @{ Old = $null } }
            @{ Case = 'the trash'; Body = @{ in_trash = $true; title = @() }; Properties = @{} }
        ) {
            Mock Confirm-NotionHighImpact { $false }

            Test-Caller -Body $Body -Properties $Properties | Should -BeNullOrEmpty
        }

        It 'asks once for each kind of question over the whole pipeline' {
            Mock Confirm-NotionHighImpact { $true }
            $answer = @{}

            $null = Test-Caller -Properties @{ A = $null } -Answer $answer
            $first = $answer.PropertyAnswer
            $null = Test-Caller -Properties @{ B = $null } -Answer $answer

            [object]::ReferenceEquals($answer.PropertyAnswer, $first) | Should -BeTrue
            [object]::ReferenceEquals($answer.PropertyAnswer, $answer.TrashAnswer) | Should -BeFalse
        }

        It 'returns nothing for the trash with -WhatIf' {
            Test-Caller -Body @{ in_trash = $true } -WhatIf | Should -BeNullOrEmpty
        }

        It 'does not ask to bring something back' {
            Mock Confirm-NotionHighImpact { $false }

            (Test-Caller -Body @{ in_trash = $false }).in_trash | Should -BeFalse
            Should -Invoke Confirm-NotionHighImpact -Times 0
        }

        It 'names what cannot be sent, and says when nothing is left' {
            Test-Caller -Properties @{ New = @{ id = 'x'; type = 'new_type' } } -WarningVariable warnings -ErrorVariable problem -ErrorAction SilentlyContinue 3>$null | Should -BeNullOrEmpty

            "$warnings" | Should -Match 'New'
            $problem[-1].FullyQualifiedErrorId | Should -Be 'NothingToChange,Test-Caller'
            "$problem" | Should -Match 'data source ds1'
        }
    }
}
