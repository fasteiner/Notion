BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Remove-NotionView' {
    BeforeAll { Start-NotionTestServer }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should delete the view' {
        Add-NotionTestResponse -Body @{ object = 'view'; id = 'v1'; type = 'table' }

        (Remove-NotionView -ViewId 'v1' -Confirm:$false).id | Should -Be 'v1'

        $request = Get-NotionTestRequest
        $request.Method | Should -Be 'DELETE'
        $request.Path | Should -Be '/v1/views/v1'
        $request.Headers['Notion-Version'] | Should -Be '2025-09-03'
    }

    It 'Should delete the views of the pipeline' {
        1..2 | ForEach-Object { Add-NotionTestResponse -Body @{ object = 'view'; id = "v$_" } }

        $null = [notion_view]::ConvertFromObject([pscustomobject]@{ object = 'view'; id = 'v1' }), 'v2' | Remove-NotionView -Confirm:$false

        (Get-NotionTestRequest).Path | Should -Be @('/v1/views/v1', '/v1/views/v2')
    }

    It 'Should delete nothing with -WhatIf' {
        Remove-NotionView -ViewId 'v1' -WhatIf | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should ask by default' {
        (Get-Command Remove-NotionView).ScriptBlock.Attributes.Where({ $_ -is [System.Management.Automation.CmdletBindingAttribute] }).ConfirmImpact | Should -Be 'High'
    }

    It 'Should pass on that the last view cannot be deleted' {
        Add-NotionTestError -Status 400 -Message 'Cannot delete the last view of a database. Delete the database instead.'

        Remove-NotionView -ViewId 'v1' -Confirm:$false -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

        "$problem" | Should -Match 'last view'
    }
}
