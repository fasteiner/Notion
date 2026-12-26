BeforeDiscovery {
    Import-Module "$PSScriptRoot/../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'The shared test helper' {
    BeforeAll { Start-NotionTestServer }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should answer the module and keep the request' {
        Add-NotionTestResponse -Body @{ object = 'page'; id = 'p1' }

        (Invoke-NotionApiCall -uri '/pages/p1').id | Should -Be 'p1'

        $request = Get-NotionTestRequest
        $request.Method | Should -Be 'GET'
        $request.Path | Should -Be '/v1/pages/p1'
        $request.Headers['Notion-Version'] | Should -Be '2022-06-28'
        $request.Headers['Authorization'] | Should -Be 'Bearer not-a-real-token'
    }

    It 'Should keep the body as sent' {
        Add-NotionTestResponse -Body '{"object":"page","id":"p2"}'

        $null = Invoke-NotionApiCall -uri '/pages/p2' -method PATCH -body @{ in_trash = $true }

        (Get-NotionTestRequest).Body.in_trash | Should -BeTrue
    }

    It 'Should answer in the order queued' {
        Add-NotionTestResponse -Body @{ id = 'a' }
        Add-NotionTestResponse -Body @{ id = 'b' }

        (Invoke-NotionApiCall -uri '/pages/a').id | Should -Be 'a'
        (Invoke-NotionApiCall -uri '/pages/b').id | Should -Be 'b'
        @(Get-NotionTestRequest).Count | Should -Be 2
    }

    It 'Should answer with an error as Notion does' {
        Add-NotionTestError -Status 400 -Message 'body failed validation'

        $null = Invoke-NotionApiCall -uri '/pages/p3' -ErrorVariable problem -ErrorAction SilentlyContinue 6>$null

        "$problem" | Should -Match 'body failed validation'
    }

    It 'Should say when a test queued too few responses' {
        $null = Invoke-NotionApiCall -uri '/pages/p4' -ErrorVariable problem -ErrorAction SilentlyContinue 6>$null

        "$problem" | Should -Match '500'
    }
}
