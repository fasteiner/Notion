BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Update-NotionPage' {
    BeforeAll {
        Start-NotionTestServer
        # https://developers.notion.com/reference/patch-page, shortened
        $response = @{
            object     = 'page'
            id         = '60bdc8bd-3880-44b8-a9cd-8a145b3ffbd7'
            is_locked  = $true
            in_trash   = $false
            parent     = @{ type = 'database_id'; database_id = 'd1' }
            properties = @{
                Name  = @{ id = 'title'; type = 'title'; title = @(@{ type = 'text'; text = @{ content = 'Avocado' }; plain_text = 'Avocado' }) }
                Price = @{ id = 'BJXS'; type = 'number'; number = 2.5 }
                Made  = @{ id = 'xx'; type = 'created_time'; created_time = '2022-03-01T19:05:00.000Z' }
            }
        }

        function Get-SentJson { (Get-NotionTestRequest | Select-Object -Last 1).Text | ConvertFrom-Json | ConvertTo-Json -Depth 20 -Compress }
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        Add-NotionTestResponse -Body $response
    }

    It 'Should send the title as a property' {
        $page = Update-NotionPage -PageId 'p1' -Title 'Avocado'

        $request = @(Get-NotionTestRequest)
        $request | Should -HaveCount 1
        $request[0].Method | Should -Be 'PATCH'
        $request[0].Path | Should -Be '/v1/pages/p1'
        $request[0].Body.PSObject.Properties.Name | Should -Be 'properties'
        $request[0].Body.properties.title.title[0].text.content | Should -Be 'Avocado'
        $page | Should -BeOfType 'notion_page'
        $page.is_locked | Should -BeTrue
    }

    It 'Should keep the content with -EraseContent:$false' {
        $null = Update-NotionPage -PageId 'p1' -Title 'Avocado' -EraseContent:$false -Confirm:$false
        (Get-NotionTestRequest | Select-Object -Last 1).Body.PSObject.Properties.Name | Should -Be 'properties'
    }

    It 'Should send nothing if only -EraseContent:$false is given' {
        Update-NotionPage -PageId 'p1' -EraseContent:$false -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty
        "$problem" | Should -BeLike '*nothing to change*'
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should send <Json> for <Name>' -ForEach @(
        @{ Name = '-InTrash $false'; Arguments = @{ InTrash = $false }; Json = '{"in_trash":false}' }
        @{ Name = '-InTrash $true'; Arguments = @{ InTrash = $true }; Json = '{"in_trash":true}' }
        @{ Name = 'the old name archived'; Arguments = @{ archived = $true }; Json = '{"in_trash":true}' }
        @{ Name = 'the old name in_trash'; Arguments = @{ in_trash = $false }; Json = '{"in_trash":false}' }
        @{ Name = '-IsLocked $true'; Arguments = @{ IsLocked = $true }; Json = '{"is_locked":true}' }
        @{ Name = '-IsLocked $false'; Arguments = @{ IsLocked = $false }; Json = '{"is_locked":false}' }
        @{ Name = '-EraseContent'; Arguments = @{ EraseContent = $true }; Json = '{"erase_content":true}' }
        @{ Name = '-Icon $null'; Arguments = @{ Icon = $null }; Json = '{"icon":null}' }
        @{ Name = '-Cover $null'; Arguments = @{ Cover = $null }; Json = '{"cover":null}' }
        @{ Name = 'an emoji'; Arguments = @{ Icon = 'x' }; Json = '{"icon":{"type":"emoji","emoji":"x"}}' }
        @{ Name = 'an empty title'; Arguments = @{ Title = '' }; Json = '{"properties":{"title":{"title":[]}}}' }
        @{ Name = 'an empty number'; Arguments = @{ Properties = @{ Price = @{ type = 'number'; number = $null } } }; Json = '{"properties":{"Price":{"number":null}}}' }
    ) {
        $null = Update-NotionPage -PageId 'p1' @Arguments -Confirm:$false -ErrorAction Stop

        Get-SentJson | Should -Be $Json
    }

    It 'Should send <_> as the title' -ForEach 2025, 0 {
        $null = Update-NotionPage -PageId 'p1' -Title $_

        (Get-NotionTestRequest).Body.properties.title.title[0].text.content | Should -Be "$_"
    }

    It 'Should take ids from the pipeline' {
        Add-NotionTestResponse -Body $response

        'p1', 'p2' | Update-NotionPage -IsLocked $true | Should -HaveCount 2

        (Get-NotionTestRequest).Path | Should -Be '/v1/pages/p1', '/v1/pages/p2'
    }

    It 'Should ask before <Action>, with one answer for all pages' -ForEach @(
        @{ Action = 'Delete all blocks'; Arguments = @{ EraseContent = $true } }
        @{ Action = 'Move to trash'; Arguments = @{ InTrash = $true } }
    ) {
        $expected = $Action
        Mock -ModuleName Notion Confirm-NotionHighImpact -ParameterFilter { $Action -eq $expected } { $Answer.Seen = 1 + $Answer.Seen; $Answer.Seen -gt 1 }

        $result = 'p1', 'p2' | Update-NotionPage @Arguments

        # The first answer was no, the second yes: both came from the same hashtable
        $result | Should -HaveCount 1
        (Get-NotionTestRequest).Path | Should -Be '/v1/pages/p2'
        Should -Invoke -ModuleName Notion Confirm-NotionHighImpact -Times 2 -Exactly
    }

    It 'Should not ask when nothing is deleted' {
        Mock -ModuleName Notion Confirm-NotionHighImpact { $false }

        $null = Update-NotionPage -PageId 'p1' -Title 'A' -InTrash $false -EraseContent:$false

        Should -Invoke -ModuleName Notion Confirm-NotionHighImpact -Times 0 -Exactly
        Get-SentJson | Should -Match '"in_trash":false'
        Get-SentJson | Should -Not -Match 'erase_content'
    }

    It 'Should not clear the title with a variable that is null' {
        $null = Update-NotionPage -PageId 'p1' -Title $null -IsLocked $true

        Get-SentJson | Should -Be '{"is_locked":true}'
    }

    It 'Should send the cover from a URL' {
        $null = Update-NotionPage -PageId 'p1' -Cover 'https://example.com/cover.jpg'

        (Get-NotionTestRequest).Body.cover.external.url | Should -Be 'https://example.com/cover.jpg'
    }

    It 'Should send the properties of a page back without what only Notion can set' {
        $page = Get-NotionPage -PageId 'p1'
        Add-NotionTestResponse -Body $response

        $null = $page | Update-NotionPage -Properties $page.properties -Title 'New'

        $sent = (Get-NotionTestRequest | Select-Object -Last 1)
        $sent.Path | Should -Be '/v1/pages/60bdc8bd-3880-44b8-a9cd-8a145b3ffbd7'
        $sent.Body.properties.PSObject.Properties.Name | Sort-Object | Should -Be 'Price', 'title'
        $sent.Body.properties.title.title[0].text.content | Should -Be 'New'
        # The object of the caller stays as it was
        $page.properties['Name'].title[0].plain_text | Should -Be 'Avocado'
        $page.properties.ContainsKey('title') | Should -BeFalse
    }

    It 'Should warn about a property it cannot send' {
        $null = Update-NotionPage -PageId 'p1' -Title 'A' -WarningVariable warning -WarningAction SilentlyContinue -Properties @{
            Place = @{ id = 'abc'; type = 'not_known_yet'; not_known_yet = @{} }
        }

        "$warning" | Should -Match 'Place'
        (Get-NotionTestRequest).Body.properties.PSObject.Properties.Name | Should -Be 'title'
    }

    It 'Should send nothing with -WhatIf' {
        Update-NotionPage -PageId 'p1' -Title 'A' -InTrash $true -EraseContent -WhatIf | Should -BeNullOrEmpty

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should send nothing when a value cannot be used' {
        { Update-NotionPage -PageId 'p1' -Title 'A' -Icon @{ type = 'not_known_yet' } -ErrorAction Stop } | Should -Throw -ErrorId 'InvalidPage,Update-NotionPage'
        { Update-NotionPage -PageId 'p1' -Properties @{ X = 5 } -ErrorAction Stop } | Should -Throw -ErrorId 'InvalidPage,Update-NotionPage'

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should apply a template, and replace the content with -EraseContent' {
        $null = Update-NotionPage -PageId 'p1' -Template 'default' -EraseContent -Confirm:$false

        $sent = (Get-NotionTestRequest).Body
        $sent.template.type | Should -Be 'default'
        $sent.erase_content | Should -BeTrue
    }

    It 'Should apply a template together with -Silent' {
        $null = Update-NotionPage -PageId 'p1' -Template 'default' -Silent
        $sent = (Get-NotionTestRequest).Body
        $sent.PSObject.Properties.Name | Sort-Object | Should -Be 'notifications', 'template'
        $sent.notifications.mode | Should -Be 'silent'
    }

    It 'Should not erase the content when the template was not found' {
        Update-NotionPage -PageId 'p1' -Template $null -EraseContent -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

        $problem[-1].Exception.Message | Should -BeLike '*was not changed*Get-NotionTemplate*'
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should refuse a time zone without a template' {
        Update-NotionPage -PageId 'p1' -Title 'A' -TemplateTimeZone 'Europe/Vienna' -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty

        $problem[-1].Exception.Message | Should -BeLike '*-TemplateTimeZone*-Template*'
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should ask for no notifications with -Silent' {
        $null = Update-NotionPage -PageId 'p1' -IsLocked $true -Silent
        $body = (Get-NotionTestRequest).Body
        $body.PSObject.Properties.Name | Sort-Object | Should -Be 'is_locked', 'notifications'
        $body.notifications.mode | Should -Be 'silent'
    }

    It 'Should ask for no notifications when the content is erased with -Silent' {
        $null = Update-NotionPage -PageId 'p1' -EraseContent -Silent -Confirm:$false
        $body = (Get-NotionTestRequest).Body
        $body.PSObject.Properties.Name | Sort-Object | Should -Be 'erase_content', 'notifications'
        $body.notifications.mode | Should -Be 'silent'
    }

    It 'Should send nothing if only -Silent is given' {
        Update-NotionPage -PageId 'p1' -Silent -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty
        "$problem" | Should -BeLike '*nothing to change*'
        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should say so when there is nothing to change' {
        { Update-NotionPage -PageId 'p1' -ErrorAction Stop } | Should -Throw -ErrorId 'NothingToChange,Update-NotionPage'

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should still know the old command name' {
        $null = Update-NotionPageProperty -PageId 'p1' -title 'A'

        (Get-NotionTestRequest).Path | Should -Be '/v1/pages/p1'
    }

    It 'Should return nothing when Notion answers with an error' {
        Clear-NotionTestServer
        Add-NotionTestError -Status 400 -Message 'Price is expected to be number.'

        Update-NotionPage -PageId 'p1' -Title 'A' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}
