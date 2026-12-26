BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

BeforeAll {
    # An invented key: it must never show up in an error, a message or a log.
    $script:plainKey = "ntn_invented_test_key"
    $script:key = ConvertTo-SecureString -String $script:plainKey -AsPlainText -Force

    function New-Answer
    {
        param ($Content, [int]$StatusCode = 200, $RetryAfter, $Exception)
        [pscustomobject]@{ StatusCode = $StatusCode; RetryAfter = $RetryAfter; Content = $Content; Exception = $Exception }
    }
    function New-ListAnswer
    {
        param ([object[]]$Results = @(), $NextCursor)
        New-Answer -Content ([pscustomobject]@{
                object = "list"; results = $Results; has_more = [bool]$NextCursor; next_cursor = $NextCursor
            })
    }
    function New-Refusal
    {
        param ([int]$StatusCode, $Code, $Message = "Notion explains it.", $RetryAfter, $Reason)
        New-Answer -StatusCode $StatusCode -RetryAfter $RetryAfter -Content ([pscustomobject]@{
                object = "error"; status = $StatusCode; code = $Code; message = $Message; request_id = "req-1"
                additional_data = [pscustomobject]@{ rate_limit_reason = $Reason }
            })
    }
    # Answers each request with the next prepared answer and keeps what was sent.
    function Set-Answer
    {
        param ([object[]]$Answer)
        $script:sent = [System.Collections.Generic.List[object]]::new()
        $script:answers = [System.Collections.Generic.Queue[object]]::new($Answer)
        Mock -ModuleName Notion -CommandName Invoke-NotionHttpRequest -MockWith {
            $script:sent.Add([pscustomobject]@{ Uri = $Uri; Method = $Method; Headers = $Headers; Body = $Body; Form = $Form })
            if ($script:sent.Count -gt 20) { throw "The command does not stop asking." }
            $script:answers.Dequeue()
        }
    }
    function New-Item100
    {
        param ([int]$From = 1, [int]$Count = 100)
        $From..($From + $Count - 1) | ForEach-Object { [pscustomobject]@{ object = "block"; id = $_ } }
    }

    Mock -ModuleName Notion -CommandName Start-Sleep
    Set-NotionTestConnection -Uri "https://api.notion.com/v1" -Token $script:plainKey
}

AfterAll { Set-NotionTestConnection }

Describe "Invoke-NotionApiCall" {
    Context "Request" {
        It "Sends the key, the version and the address" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "user"; id = "u1" }))
            (Invoke-NotionApiCall "/users/me").id | Should -Be "u1"
            $sent[0].Uri | Should -BeExactly "https://api.notion.com/v1/users/me"
            $sent[0].Method | Should -Be "GET"
            $sent[0].Body | Should -BeNullOrEmpty
            $sent[0].Headers.Authorization | Should -BeExactly "Bearer $plainKey"
            $sent[0].Headers."Notion-Version" | Should -Be "2022-06-28"
        }

        It "Sends the body without indentation, because Notion limits the size of a request" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "page" }))
            $null = Invoke-NotionApiCall "/pages/1" -Method PATCH -Body @{ a = @{ b = 1, 2 } }
            $sent[0].Body | Should -BeExactly '{"a":{"b":[1,2]}}'
        }

        It "Sends a boolean as Notion writes it" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "user" }))
            $null = Invoke-NotionApiCall "/users/me" -QueryParameter @{ a = $true; }
            $sent[0].Uri | Should -BeExactly "https://api.notion.com/v1/users/me?a=true"
        }

        It "Removes white space around the key" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "user" }))
            $null = Invoke-NotionApiCall "/users/me" -APIKey (ConvertTo-SecureString -String " $plainKey`r`n" -AsPlainText -Force)
            $sent[0].Headers.Authorization | Should -BeExactly "Bearer $plainKey"
        }

        It "Uses its own API version for one call only" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "page" })), (New-Answer ([pscustomobject]@{ object = "page" }))
            $null = Invoke-NotionApiCall "/pages/1" -APIVersion "2025-09-03"
            $null = Invoke-NotionApiCall "/pages/1"
            $sent | ForEach-Object { $_.Headers."Notion-Version" } | Should -Be "2025-09-03", "2022-06-28"
        }

        It "Sends a body as JSON, with deep nesting and enum names" {
            $deep = @{ level = 0 }
            1..30 | ForEach-Object { $deep = @{ next = $deep } }
            Set-Answer (New-Answer ([pscustomobject]@{ object = "page" }))
            $null = Invoke-NotionApiCall "/pages/1" -Method PATCH -Body @{ deep = $deep; day = [DayOfWeek]::Monday }
            $sent[0].Body | Should -Match '"day":\s*"Monday"'
            $sent[0].Body | Should -Match '"level":\s*0'
        }

        It "Sends an empty value as null, because that clears a property" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "page" }))
            $null = Invoke-NotionApiCall "/pages/1" -Method PATCH -Body @{ properties = @{ Mail = @{ email = $null } } }
            $sent[0].Body -replace "\s" | Should -BeExactly '{"properties":{"Mail":{"email":null}}}'
        }

        It "Accepts an object as body" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "page" }))
            $null = Invoke-NotionApiCall "/pages/1" -Method PATCH -Body ([pscustomobject]@{ archived = $true })
            ($sent[0].Body | ConvertFrom-Json).archived | Should -BeTrue
        }

        It "Sends an empty object when a POST request has no body" {
            Set-Answer (New-ListAnswer)
            Invoke-NotionApiCall "/search" -Method POST
            $sent[0].Body | Should -Be "{}"
        }

        It "Refuses a full address outside of the connected API: <uri>" -ForEach @(
            @{ uri = "https://example.com/v1/users" }
            @{ uri = "https://api.notion.com/v1.example.com/users" }
            @{ uri = "https://api.notion.com.example.com/v1/users" }
            @{ uri = "https://api.notion.com:8443/v1/users" }
            @{ uri = "https://api.notion.com/v1/../v2/users" }
            @{ uri = "https://api.notion.com@example.com/v1/users" }
            @{ uri = "http://api.notion.com/v1/users" }
            @{ uri = "ftp://api.notion.com/v1/users" }
        ) {
            Set-Answer @()
            { Invoke-NotionApiCall $uri -ErrorAction Stop } | Should -Throw -ErrorId "UriNotAllowed,Invoke-NotionApiCall"
            $sent.Count | Should -Be 0
        }

        It "Accepts the full address of an endpoint" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "page"; id = "p1" }))
            (Invoke-NotionApiCall "https://api.notion.com/v1/pages/p1").id | Should -Be "p1"
        }

        It "Sends a key of its own to another address, but only over https" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "user" }))
            $null = Invoke-NotionApiCall "https://notion.example.com/v1/users/me" -APIKey $key
            $sent.Count | Should -Be 1
            { Invoke-NotionApiCall "http://notion.example.com/v1/users/me" -APIKey $key -ErrorAction Stop } | Should -Throw -ErrorId "UriNotAllowed,Invoke-NotionApiCall"
            $sent.Count | Should -Be 1
        }

        It "Adds query parameters, repeats arrays and leaves them out of the body (<method>)" -ForEach @{ method = "GET" }, @{ method = "POST" } {
            Set-Answer (New-ListAnswer)
            Invoke-NotionApiCall "/databases/1/query" -Method $method -QueryParameter ([ordered]@{ filter_properties = "title", "a%3Bc"; name = "x & y"; empty = $null })
            $sent[0].Uri | Should -BeExactly "https://api.notion.com/v1/databases/1/query?filter_properties=title&filter_properties=a%253Bc&name=x%20%26%20y"
            if ($method -eq "POST") { $sent[0].Body | Should -Be "{}" }
        }

        It "Sends a form instead of a body" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "file_upload" }))
            $null = Invoke-NotionApiCall "/file_uploads/1/send" -Method POST -Form @{ part_number = "1" }
            $sent[0].Form.part_number | Should -Be "1"
            $sent[0].Body | Should -BeNullOrEmpty
            { Invoke-NotionApiCall "/file_uploads/1/send" -Method POST -Form @{} -Body @{} } | Should -Throw
        }

        It "Says what to do without a key" {
            InModuleScope -ModuleName Notion { $script:keptKey = $script:NotionAPIKey; $script:NotionAPIKey = $null }
            try
            {
                { Invoke-NotionApiCall "/users" -ErrorAction Stop } | Should -Throw "*Connect-Notion*" -ErrorId "APIKeyNotSet,Invoke-NotionApiCall"
            }
            finally
            {
                InModuleScope -ModuleName Notion { $script:NotionAPIKey = $script:keptKey }
            }
        }
    }

    Context "Lists" {
        It "Returns all items of a list with 250 items" {
            Set-Answer (New-ListAnswer (New-Item100 1) "c 1&x"), (New-ListAnswer (New-Item100 101) "c2"), (New-ListAnswer (New-Item100 201 50))
            $result = Invoke-NotionApiCall "/blocks/1/children"
            $result.Count | Should -Be 250
            $result.id | Should -Be (1..250)
            $sent.Uri | Should -BeExactly @(
                "https://api.notion.com/v1/blocks/1/children"
                "https://api.notion.com/v1/blocks/1/children?start_cursor=c%201%26x"
                "https://api.notion.com/v1/blocks/1/children?start_cursor=c2"
            )
        }

        It "Joins several parameters with &, also behind an existing one" {
            Set-Answer (New-ListAnswer (New-Item100 1 10) "c1"), (New-ListAnswer (New-Item100 11 10))
            $null = Invoke-NotionApiCall "/comments?block_id=1" -PageSize 10
            $sent[0].Uri | Should -BeExactly "https://api.notion.com/v1/comments?block_id=1&page_size=10"
            $sent[1].Uri | Should -BeExactly "https://api.notion.com/v1/comments?block_id=1&page_size=10&start_cursor=c1"
        }

        It "Stops at -First <first> and asks only for what is missing" -ForEach @(
            @{ first = 1; sizes = @(1) }
            @{ first = 100; sizes = @(100) }
            @{ first = 150; sizes = 100, 50 }
        ) {
            Set-Answer (New-ListAnswer (New-Item100 1 $sizes[0]) "c1"), (New-ListAnswer (New-Item100 101 50) "c2")
            $result = @(Invoke-NotionApiCall "/users" -First $first)
            $result.id | Should -Be (1..$first)
            $sent.Count | Should -Be $sizes.Count
            $sent | ForEach-Object { [int]($_.Uri -replace ".*page_size=(\d+).*", '$1') } | Should -Be $sizes
        }

        It "Never returns more than -First, even if Notion sends more" {
            Set-Answer (New-ListAnswer (New-Item100 1) "c1")
            @(Invoke-NotionApiCall "/users" -First 3).id | Should -Be 1, 2, 3
        }

        It "Puts the paging parameters of a POST request into the body and leaves the caller's body alone" {
            Set-Answer (New-ListAnswer (New-Item100 1) "c1"), (New-ListAnswer (New-Item100 101 1))
            $body = @{ query = "x" }
            @(Invoke-NotionApiCall "/search" -Method POST -Body $body -PageSize 100).Count | Should -Be 101
            $second = $sent[1].Body | ConvertFrom-Json
            $second.start_cursor | Should -Be "c1"
            $second.page_size | Should -Be 100
            $second.query | Should -Be "x"
            $sent[1].Uri | Should -Not -Match "\?"
            $body.Keys | Should -Be "query"
        }

        It "Returns the whole answer with all items with -Raw" {
            $first = New-ListAnswer (New-Item100 1) "c1"
            $second = New-ListAnswer (New-Item100 101 20)
            $second.Content | Add-Member -NotePropertyName property_item -NotePropertyValue ([pscustomobject]@{ type = "rollup" })
            Set-Answer $first, $second
            $answer = Invoke-NotionApiCall "/pages/1/properties/2" -Raw
            $answer.object | Should -Be "list"
            $answer.results.Count | Should -Be 120
            $answer.property_item.type | Should -Be "rollup"
            $answer.has_more | Should -BeFalse
        }

        It "Returns an empty list as the whole answer with -Raw" {
            Set-Answer (New-ListAnswer)
            $answer = Invoke-NotionApiCall "/pages/1/properties/2" -Raw
            $answer.object | Should -Be "list"
            $answer.results.Count | Should -Be 0
        }

        It "Reads all pages of the list that -ItemField names" {
            Set-Answer (New-Answer ([pscustomobject]@{ templates = New-Item100 1; has_more = $true; next_cursor = "c1" })),
            (New-Answer ([pscustomobject]@{ templates = New-Item100 101 20; has_more = $false; next_cursor = $null }))
            @(Invoke-NotionApiCall "/data_sources/1/templates" -ItemField templates).Count | Should -Be 120
            $sent[1].Uri | Should -Match "start_cursor=c1"
        }

        It "Keeps the name of such a list with -Raw" {
            Set-Answer (New-Answer ([pscustomobject]@{ templates = New-Item100 1; has_more = $true; next_cursor = "c1" })),
            (New-Answer ([pscustomobject]@{ templates = New-Item100 101 20; has_more = $false; next_cursor = $null }))
            $answer = Invoke-NotionApiCall "/data_sources/1/templates" -ItemField templates -Raw
            $answer.templates.Count | Should -Be 120
            $answer.PSObject.Properties.Name | Should -Not -Contain "results"
        }

        It "Does not lose items when the last answer has no next_cursor" {
            Set-Answer (New-Answer ([pscustomobject]@{ templates = New-Item100 1; has_more = $true; next_cursor = "c1" })),
            (New-Answer ([pscustomobject]@{ templates = New-Item100 101 20; has_more = $false }))
            @(Invoke-NotionApiCall "/data_sources/1/templates" -ItemField templates).Count | Should -Be 120
        }

        It "Writes an error when a further answer is no list" {
            Set-Answer (New-ListAnswer (New-Item100 1) "c1"), (New-Answer ([pscustomobject]@{ object = "page"; id = 1 }))
            Invoke-NotionApiCall "/users" -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty
            $problem[0].FullyQualifiedErrorId | Should -BeLike "Notion.IncompleteList*"
        }

        It "Writes an error when there is no field with the name of -ItemField" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "page"; id = 1 }))
            Invoke-NotionApiCall "/pages/1" -ItemField templates -ErrorAction SilentlyContinue -ErrorVariable problem | Should -BeNullOrEmpty
            "$($problem[0])" | Should -BeLike "*'templates'*"
        }

        It "Returns <Case> as it is" -ForEach @(
            @{ Case = "a list with results, but without object"; Answer = [pscustomobject]@{ results = @(1, 2); has_more = $true; next_cursor = "c1" } }
            @{ Case = "a list with another name than results"; Answer = [pscustomobject]@{ templates = @(1, 2); has_more = $true; next_cursor = "c1" } }
            @{ Case = "an object with has_more"; Answer = [pscustomobject]@{ object = "page"; items = @(1, 2); has_more = $false; next_cursor = $null } }
            @{ Case = "an answer with two lists"; Answer = [pscustomobject]@{ a = @(1); b = @(2); has_more = $false; next_cursor = $null } }
            @{ Case = "an answer with a list, but without pages"; Answer = [pscustomobject]@{ a = @(1, 2) } }
        ) {
            Set-Answer (New-Answer $Answer)
            (Invoke-NotionApiCall "/something" | ConvertTo-Json -Compress) | Should -Be ($Answer | ConvertTo-Json -Compress)
        }

        It "Returns nothing for an empty list" {
            Set-Answer (New-ListAnswer)
            @(Invoke-NotionApiCall "/users").Count | Should -Be 0
        }

        It "Warns once when Notion ends the list early" {
            $first = New-ListAnswer (New-Item100 1) "c1"
            $second = New-ListAnswer (New-Item100 101)
            $first, $second | ForEach-Object {
                $_.Content | Add-Member -NotePropertyName request_status -NotePropertyValue ([pscustomobject]@{ type = "incomplete"; incomplete_reason = "query_result_limit_reached" })
            }
            Set-Answer $first, $second
            $result = Invoke-NotionApiCall "/databases/1/query" -Method POST -WarningAction SilentlyContinue -WarningVariable said
            $result.Count | Should -Be 200
            @($said).Count | Should -Be 1
            $said | Should -Match "query_result_limit_reached"
            Set-Answer $first
            (Invoke-NotionApiCall "/databases/1/query" -Method POST -First 10 -WarningVariable said).Count | Should -Be 10
            @($said).Count | Should -Be 0 -Because "everything that was asked for has arrived"
        }

        It "Sends a <method> request once, even if Notion has more items than the answer holds" -ForEach @{ method = "PATCH" }, @{ method = "PUT" }, @{ method = "DELETE" } {
            Set-Answer (New-ListAnswer (New-Item100 1 3) "c1"), (New-ListAnswer (New-Item100 4 3))
            $result = Invoke-NotionApiCall "/blocks/1/children" -Method $method -Body @{ children = @() }
            $result.id | Should -Be 1, 2, 3
            $sent.Count | Should -Be 1
        }

        It "Follows the cursor of an endpoint it does not know" {
            Set-Answer (New-ListAnswer (New-Item100 1 2) "c1"), (New-ListAnswer (New-Item100 3 1))
            @(Invoke-NotionApiCall "/something_new").Count | Should -Be 3
        }

        It "Writes an error instead of an incomplete list when the cursor <case>" -ForEach @(
            @{ case = "is missing"; second = $null }
            @{ case = "does not move"; second = "c1" }
        ) {
            $broken = New-ListAnswer (New-Item100 101) "c1"
            $broken.Content.next_cursor = $second
            Set-Answer (New-ListAnswer (New-Item100 1) "c1"), $broken
            $result = Invoke-NotionApiCall "/users" -ErrorAction SilentlyContinue -ErrorVariable failed
            $result | Should -BeNullOrEmpty
            $failed.FullyQualifiedErrorId | Should -Contain "Notion.IncompleteList,Invoke-NotionApiCall"
        }

        It "Returns nothing but the error when a later answer is refused" {
            Set-Answer (New-ListAnswer (New-Item100 1) "c1"), (New-Refusal 403 "restricted_resource")
            $result = Invoke-NotionApiCall "/users" -ErrorAction SilentlyContinue -ErrorVariable failed
            $result | Should -BeNullOrEmpty
            $failed.Count | Should -Be 1
        }
    }

    Context "Slowed down by Notion" {
        It "Waits as long as Notion asks and sends the same request again (HTTP <status>)" -ForEach @(
            @{ status = 429; code = "rate_limited" }
            @{ status = 529; code = "service_overload" }
        ) {
            Set-Answer (New-Refusal $status $code -RetryAfter 7), (New-Answer ([pscustomobject]@{ object = "user"; id = "u1" }))
            $result = Invoke-NotionApiCall "/users/me" -ErrorAction Stop -WarningAction SilentlyContinue -WarningVariable said
            $result.id | Should -Be "u1"
            $sent[1].Headers.Authorization | Should -BeExactly "Bearer $plainKey"
            "$said" | Should -Match "Waiting 7 seconds"
            Should -Invoke -ModuleName Notion -CommandName Start-Sleep -Times 1 -Exactly -ParameterFilter { $Seconds -eq 7 }
        }

        It "Gives up after five retries and says why" {
            Set-Answer @(1..6 | ForEach-Object { New-Refusal 429 "rate_limited" -RetryAfter 1 })
            { Invoke-NotionApiCall "/users" -ErrorAction Stop -WarningAction SilentlyContinue } |
                Should -Throw -ErrorId "Notion.rate_limited,Invoke-NotionApiCall"
            $sent.Count | Should -Be 6
        }

        It "Does not retry when Notion has blocked the integration" {
            Set-Answer (New-Refusal 429 "rate_limited" -RetryAfter 1 -Reason "public_api_request_blocked")
            { Invoke-NotionApiCall "/users" -ErrorAction Stop } | Should -Throw
            $sent.Count | Should -Be 1
        }
    }

    Context "Errors" {
        It "HTTP <status> becomes an error of the category <category>" -ForEach @(
            @{ status = 400; code = "validation_error"; category = "InvalidArgument" }
            @{ status = 401; code = "unauthorized"; category = "AuthenticationError" }
            @{ status = 403; code = "restricted_resource"; category = "PermissionDenied" }
            @{ status = 404; code = "object_not_found"; category = "ObjectNotFound" }
            @{ status = 409; code = "conflict_error"; category = "ResourceBusy" }
            @{ status = 500; code = "internal_server_error"; category = "ResourceUnavailable" }
            @{ status = 502; code = "bad_gateway"; category = "ResourceUnavailable" }
            @{ status = 503; code = "service_unavailable"; category = "ResourceUnavailable" }
            @{ status = 504; code = "gateway_timeout"; category = "ResourceUnavailable" }
        ) {
            # A server error is repeated up to five times.
            Set-Answer @(1..6 | ForEach-Object { New-Refusal $status $code "Notion explains it." })
            $result = Invoke-NotionApiCall "/pages/1" -ErrorAction SilentlyContinue -ErrorVariable failed -WarningAction SilentlyContinue
            $result | Should -BeNullOrEmpty
            $failed.Count | Should -Be 1
            $failed[0].FullyQualifiedErrorId | Should -Be "Notion.$code,Invoke-NotionApiCall"
            $failed[0].CategoryInfo.Category | Should -Be $category
            $failed[0].Exception.Message | Should -Match "$status.*$code.*Notion explains it\."
            $failed[0].TargetObject.RequestId | Should -Be "req-1"
        }

        It "Does not take an answer that cannot be read for a success (<content>)" -ForEach @(
            @{ content = "<html>Please sign in</html>" }
            @{ content = $null }
        ) {
            Set-Answer (New-Answer $content)
            { Invoke-NotionApiCall "/users/me" -ErrorAction Stop } | Should -Throw -ErrorId "Notion.InvalidAnswer,Invoke-NotionApiCall"
        }

        It "Sends nothing if the body cannot become JSON" {
            Set-Answer (New-ListAnswer (New-Item100 1 3))
            $result = Invoke-NotionApiCall "/databases/1/query" -Method POST -Body @{ filter = @{ 2024 = 1 } } -ErrorAction SilentlyContinue -ErrorVariable failed
            $result | Should -BeNullOrEmpty
            $failed.Count | Should -Be 1
            $failed[0].FullyQualifiedErrorId | Should -Be "BodyNotValid,Invoke-NotionApiCall"
            $sent.Count | Should -Be 0
        }

        It "Returns the answer when the log file cannot be written" {
            Set-Answer (New-Answer ([pscustomobject]@{ object = "page"; id = "p1" }))
            $page = Invoke-NotionApiCall "/pages" -Method POST -FileName (Join-Path $TestDrive "missing" "a.log") -ErrorAction Stop -ErrorVariable failed -WarningVariable said -WarningAction SilentlyContinue
            $page.id | Should -Be "p1"
            $failed.Count | Should -Be 0
            "$said" | Should -Match "a\.log"
        }

        It "Handles an answer that is no JSON" {
            Set-Answer (New-Answer "<html>Bad gateway</html>" -StatusCode 502)
            { Invoke-NotionApiCall "/users" -Method POST -ErrorAction Stop } | Should -Throw "*502*" -ErrorId "Notion.HTTP502,Invoke-NotionApiCall"
        }

        It "Reports a lost connection" {
            Set-Answer (New-Answer -StatusCode 0 -Exception ([System.Net.Http.HttpRequestException]::new("No such host is known.")))
            $failed = { Invoke-NotionApiCall "/users" -ErrorAction Stop } | Should -Throw "*No such host*" -PassThru
            $failed.CategoryInfo.Category | Should -Be "ConnectionError"
        }

        It "Leaves the session's list of errors alone and writes nothing to the console" {
            $Error.Clear()
            Write-Error "An older error" -ErrorAction SilentlyContinue
            Set-Answer (New-Refusal 404 "object_not_found")
            $information = Invoke-NotionApiCall "/pages/1" -ErrorAction SilentlyContinue 6>&1
            $information | Should -BeNullOrEmpty
            $Error.Exception.Message | Should -Contain "An older error"
        }

        It "Describes a request by method, address and status only" {
            $log = Join-Path $TestDrive "notion.log"
            Set-Answer (New-Refusal 400 "validation_error")
            $said = Invoke-NotionApiCall "/pages/1" -Method PATCH -Body @{ text = "private words" } -FileName $log -Verbose -Debug -ErrorAction Continue -ErrorVariable failed *>&1
            $all = @($said; $failed; $failed.TargetObject; $failed.Exception) | Format-List -Property * -Force | Out-String
            $all += Get-Content -Path $log -Raw
            $all | Should -Match "PATCH https://api.notion.com/v1/pages/1: HTTP 400"
            $all | Should -Not -Match $plainKey
            $all | Should -Not -Match "private words"
        }
    }
}
