BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Confirm-NotionPropertyRemoval' {
    It 'Should say no with -WhatIf and yes with -Confirm:$false' {
        InModuleScope Notion {
            Confirm-NotionPropertyRemoval -DatabaseId 'd1' -Property 'Score' -WhatIf | Should -BeFalse
            Confirm-NotionPropertyRemoval -DatabaseId 'd1' -Property 'Score' -Confirm:$false | Should -BeTrue
        }
    }

    It 'Should follow -WhatIf of the calling command' {
        InModuleScope Notion {
            function Test-Caller
            {
                [CmdletBinding(SupportsShouldProcess = $true)]
                param ()
                Confirm-NotionPropertyRemoval -DatabaseId 'd1' -Property 'Score'
            }
            Test-Caller -WhatIf | Should -BeFalse
            Test-Caller -Confirm:$false | Should -BeTrue
        }
    }
}
