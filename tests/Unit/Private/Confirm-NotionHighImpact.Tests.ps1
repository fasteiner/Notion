BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Confirm-NotionHighImpact' {
    It 'Should follow -WhatIf and -Confirm of the calling command' {
        InModuleScope Notion {
            function Test-Caller
            {
                [CmdletBinding(SupportsShouldProcess = $true)]
                param ()
                Confirm-NotionHighImpact -Target 'Page p1' -Action 'Erase the content'
            }
            Test-Caller -WhatIf | Should -BeFalse
            Test-Caller -Confirm:$false | Should -BeTrue
        }
    }
}
