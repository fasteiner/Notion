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

        It 'refuses properties without a definition, and asks nothing' {
            Mock Confirm-NotionHighImpact { $true }

            Test-Caller -Body @{ in_trash = $true } -Properties @{ B = $null; A = $null; Done = @{ checkbox = @{} } } -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

            $problem[-1].FullyQualifiedErrorId | Should -Be 'PropertyIsNull,Test-Caller'
            "$($problem[-1])" | Should -Match 'data source ds1 was not changed.*: A, B\.'
            Should -Invoke Confirm-NotionHighImpact -Times 0
        }

        It 'returns nothing when the trash is declined' {
            Mock Confirm-NotionHighImpact { $false }

            Test-Caller -Body @{ in_trash = $true; title = @() } | Should -BeNullOrEmpty
        }

        It 'passes the answers of the caller on, so that "Yes to All" counts for the whole pipeline' {
            Mock Confirm-NotionHighImpact { $Answer.Asked = 1 + $Answer.Asked; $true }
            $answer = @{}

            1..2 | ForEach-Object { $null = Test-Caller -Body @{ in_trash = $true } -Answer $answer }

            $answer.Asked | Should -Be 2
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
