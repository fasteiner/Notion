BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Get-NotionCustomEmoji' {
    BeforeAll {
        Start-NotionTestServer
        $bufo = @{ id = '45ce454c-d427-4f53-9489-e5d0f3d1db6b'; name = 'bufo'; url = 'https://example.com/bufo.png' }
        $party = @{ id = '55ce454c-d427-4f53-9489-e5d0f3d1db6b'; name = 'party'; url = 'https://example.com/party.png' }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    It 'Should list all custom emojis' {
        Add-NotionTestList -Results $bufo, $party

        $result = Get-NotionCustomEmoji

        $result.Count | Should -Be 2
        $result | Should -BeOfType [notion_custom_emoji]
        $result.custom_emoji.name | Should -Be @('bufo', 'party')
        $request = Get-NotionTestRequest
        $request.Method | Should -Be 'GET'
        $request.Path | Should -Be '/v1/custom_emojis'
        $request.Query | Should -Not -Match 'name='
    }

    It 'Should ask Notion for the name' {
        Add-NotionTestList -Results $bufo

        $result = Get-NotionCustomEmoji -Name 'bufo & co'

        $result.custom_emoji.id | Should -Be '45ce454c-d427-4f53-9489-e5d0f3d1db6b'
        (Get-NotionTestRequest).Query | Should -Match '[?&]name=bufo(%20|\+)%26(%20|\+)co(&|$)'
    }

    It 'Should look up every name from the pipeline' {
        Add-NotionTestList -Results $bufo
        Add-NotionTestList -Results $party

        $result = 'bufo', 'party' | Get-NotionCustomEmoji

        $result.custom_emoji.name | Should -Be @('bufo', 'party')
        @(Get-NotionTestRequest).Count | Should -Be 2
    }

    It 'Should return nothing when the workspace has no custom emojis' {
        Mock -ModuleName Notion -CommandName Invoke-NotionApiCall -MockWith { }

        Get-NotionCustomEmoji | Should -BeNullOrEmpty
    }

    It 'Should write an error for a name that does not exist' {
        Add-NotionTestList
        Add-NotionTestList -Results $party

        $result = 'bufoo', 'party' | Get-NotionCustomEmoji -ErrorVariable problem -ErrorAction SilentlyContinue

        $result.custom_emoji.name | Should -Be 'party'
        @($problem) | Should -HaveCount 1
        $problem[0].FullyQualifiedErrorId | Should -Be 'CustomEmojiNotFound,Get-NotionCustomEmoji'
        $problem[0].CategoryInfo.Category | Should -Be 'ObjectNotFound'
        "$problem" | Should -Match "'bufoo'"
    }

    It 'Should stop at a name that does not exist when told so' {
        Add-NotionTestList

        { Get-NotionCustomEmoji -Name 'bufoo' -ErrorAction Stop } | Should -Throw -ErrorId 'CustomEmojiNotFound*'
    }

    It 'Should not remove an icon for a name that does not exist (<_>)' -ForEach 'Continue', 'SilentlyContinue' {
        Add-NotionTestList
        Add-NotionTestResponse -Body @{ object = 'page'; id = 'p1' }

        # In a pipeline of its own, as in a script: within the try of Pester, every error ends the whole statement
        $shell = [powershell]::Create('CurrentRunspace')
        $null = $shell.AddScript("`$ErrorActionPreference = '$_'; Update-NotionPage -PageId p1 -Icon (Get-NotionCustomEmoji -Name 'bufoo')")
        try { $null = $shell.Invoke() } catch { $null = $_ } finally { $shell.Dispose() }

        (Get-NotionTestRequest).Where({ $_.Method -eq 'PATCH' }) | Should -BeNullOrEmpty
    }

    It 'Should write only the error of Notion when a name cannot be looked up' {
        Add-NotionTestError -Status 400 -Message 'body failed validation'

        $null = Get-NotionCustomEmoji -Name 'bufo' -ErrorVariable problem -ErrorAction SilentlyContinue

        "$problem" | Should -Match 'body failed validation'
        "$problem" | Should -Not -Match 'CustomEmojiNotFound|There is no'
    }

    It 'Should write no error for a workspace without custom emojis' {
        Add-NotionTestList

        Get-NotionCustomEmoji -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeNullOrEmpty

        $problem | Should -BeNullOrEmpty
    }

    It 'Should return nothing but the error when Notion refuses the request' {
        Add-NotionTestError -Status 400 -Message 'body failed validation'

        $result = Get-NotionCustomEmoji -ErrorVariable problem -ErrorAction SilentlyContinue 6>$null

        $result | Should -BeNullOrEmpty
        "$problem" | Should -Match 'body failed validation'
    }

    It 'Should return an icon that New-NotionPage sends' {
        Add-NotionTestList -Results $bufo
        $icon = Get-NotionCustomEmoji -Name 'bufo'
        Clear-NotionTestServer
        Add-NotionTestResponse -Body @{
            object = 'page'
            id     = 'p1'
            parent = @{ type = 'page_id'; page_id = 'p0' }
            icon   = @{ type = 'custom_emoji'; custom_emoji = $bufo }
        }

        $page = New-NotionPage -parent_obj @{ type = 'page_id'; page_id = 'p0' } -Title 'Bufo' -Icon $icon

        (Get-NotionTestRequest).Body.icon.type | Should -Be 'custom_emoji'
        (Get-NotionTestRequest).Body.icon.custom_emoji.id | Should -Be '45ce454c-d427-4f53-9489-e5d0f3d1db6b'
        $page.icon.custom_emoji.name | Should -Be 'bufo'
    }
}
