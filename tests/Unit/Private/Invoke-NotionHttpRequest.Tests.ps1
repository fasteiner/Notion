BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

BeforeAll {
    $script:token = "not-a-real-token"
    $script:nobody = "http://localhost:1/v1/users"
    Start-NotionTestServer -Token $script:token
    $script:address = InModuleScope Notion { $script:NotionApiUri }

    function Send-Request
    {
        param ([string]$Uri = "$script:address/users", [string]$Method = "GET", [hashtable]$More = @{})
        $request = @{ Uri = $Uri; Method = $Method; Headers = @{ Authorization = "Bearer $script:token" } }
        foreach ($name in $More.Keys) { $request[$name] = $More[$name] }
        InModuleScope Notion -Parameters @{ request = $request } { Invoke-NotionHttpRequest @request }
    }
    # Everything that can be read from the errors of the session.
    function Get-ErrorText
    {
        $Error | ForEach-Object { $_; $_.TargetObject; $_.Exception; $_.Exception.Response; $_.Exception.Response.RequestMessage } |
            Format-List -Property * -Force | Out-String -Width 500
    }
}

AfterAll { Stop-NotionTestServer }

Describe "Invoke-NotionHttpRequest" {
    BeforeEach {
        $Error.Clear()
        Clear-NotionTestServer
    }

    It "Sends the request and reads the answer, with umlauts and emojis both ways" {
        Add-NotionTestResponse -Body '{"object":"user","name":"Zoë 🎉","at":"2026-09-15T09:00:00.000+02:00"}'
        $answer = Send-Request "$address/users?a=1&b=2" -Method POST -More @{ Body = '{"text":"Grüße 🎄"}' }
        $answer.StatusCode | Should -Be 200
        $answer.Content.name | Should -BeExactly "Zoë 🎉"
        $answer.Content.at | Should -BeExactly "2026-09-15T09:00:00.000+02:00"
        $answer.Exception | Should -BeNullOrEmpty
        $request = Get-NotionTestRequest
        $request.Method | Should -Be "POST"
        $request.Path | Should -BeExactly "/v1/users"
        $request.Query | Should -BeExactly "?a=1&b=2"
        $request.Text | Should -BeExactly '{"text":"Grüße 🎄"}'
        $request.Headers["Content-Type"] | Should -Match "charset=utf-8"
        $request.Headers["Authorization"] | Should -BeExactly "Bearer $token"
    }

    It "Sends a file as multipart/form-data" {
        $file = New-Item -Path $TestDrive -Name "note.txt" -Value "Grüße" -ItemType File
        Add-NotionTestResponse -Body @{ object = "file_upload" }
        (Send-Request -Method POST -More @{ Form = @{ file = $file } }).StatusCode | Should -Be 200
        $request = InModuleScope NotionTest { $script:server.Requests.ToArray()[0] }
        $request.Headers["Content-Type"] | Should -Match "^multipart/form-data"
        $text = [System.Text.Encoding]::UTF8.GetString($request.Bytes)
        $text | Should -Match "note.txt"
        $text | Should -Match "Grüße"
    }

    It "Returns the waiting time Notion asks for" {
        Add-NotionTestError -Status 429 -Code "rate_limited" -Headers @{ "Retry-After" = "7" }
        $answer = Send-Request
        $answer.StatusCode | Should -Be 429
        $answer.RetryAfter | Should -Be 7
        $answer.Content.code | Should -Be "rate_limited"
    }

    It "Returns a refused request without an error of its own (<text>)" -ForEach @(
        @{ text = '{"code":"validation_error"}' }
        @{ text = "<html><p>Bad gateway</html>" }
        @{ text = "" }
    ) {
        Add-NotionTestResponse -Status 502 -Body $text
        $answer = Send-Request
        $answer.StatusCode | Should -Be 502
        $answer.RetryAfter | Should -BeNullOrEmpty
        $Error.Count | Should -Be 0
    }

    It "Returns the reason when there is no answer" {
        Write-Error "An older error" -ErrorAction SilentlyContinue
        $answer = Send-Request $nobody
        $answer.StatusCode | Should -Be 0
        $answer.Exception | Should -BeOfType [System.Exception]
        $Error.Exception.Message | Should -Be "An older error"
    }

    It "Adds nothing to a full list of errors" {
        1..300 | ForEach-Object { Write-Error "Older error $_" -ErrorAction SilentlyContinue }
        $null = Send-Request $nobody
        $Error[0].Exception.Message | Should -Be "Older error 300"
        Get-ErrorText | Should -Not -Match $token
    }
}

Describe "What the caller sees of a request" {
    BeforeAll {
        Mock -ModuleName Notion -CommandName Start-Sleep
        function Get-Seen
        {
            param ($Streams, [string]$Log)
            @(
                $Streams | Out-String -Width 500
                Get-ErrorText
                if ($Log) { Get-Content -Path $Log -Raw -ErrorAction Ignore }
                foreach ($record in @($Streams | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] }) + @($Error))
                {
                    $record | Get-Error | Out-String -Width 500
                    $record | ConvertTo-Json -Depth 3 -WarningAction SilentlyContinue
                    [System.Management.Automation.PSSerializer]::Serialize($record, 3)
                }
            ) -join "`n"
        }
    }
    BeforeEach {
        $Error.Clear()
        Clear-NotionTestServer
    }

    It "Checks the key before it is sent: <case>" -ForEach @(
        @{ case = "a line break"; value = "qzone`nqztwo" }
        @{ case = "a quotation mark"; value = 'qzone"qztwo' }
        @{ case = "a space"; value = "qzone qztwo" }
        @{ case = "an umlaut"; value = "qzoneüqztwo" }
        @{ case = "white space only"; value = " " }
    ) {
        $log = Join-Path $TestDrive "$([guid]::NewGuid()).log"
        $key = ConvertTo-SecureString -String $value -AsPlainText -Force
        $DebugPreference = "Continue"
        $streams = & {
            try { Invoke-NotionApiCall "/users/me" -APIKey $key -FileName $log -Verbose -Debug } catch { Write-Error $_ -ErrorAction Continue }
            Connect-Notion -BearerToken $key -ApiUrl $address -Verbose -Debug -ErrorAction Continue
        } *>&1
        $DebugPreference = "SilentlyContinue"
        $seen = Get-Seen $streams $log
        $seen | Should -Match "API key"
        $seen | Should -Not -Match "qzone|qztwo"
        @(Get-NotionTestRequest).Count | Should -Be 0
    }

    It "Reports one error only, without the headers: <case>" -ForEach @(
        @{ case = "no connection"; uri = "http://localhost:1/v1/users" }
        @{ case = "no JSON"; uri = $null }
    ) {
        Add-NotionTestResponse -Status 502 -Body "<html>Bad gateway</html>"
        $key = ConvertTo-SecureString -String "qzone" -AsPlainText -Force
        $null = Invoke-NotionApiCall ($uri ?? "$address/users") -Method POST -APIKey $key -ErrorAction SilentlyContinue -ErrorVariable failed
        $failed.Count | Should -Be 1
        $failed[0].FullyQualifiedErrorId | Should -Match "Invoke-NotionApiCall$"
        Get-Seen @($failed) "" | Should -Not -Match "qzone"
        $failed | Format-List -Property * -Force | Out-String -Width 500 | Should -Not -Match "qzone"
    }

    It "Gives up a silent connection after the time limit" {
        $silent = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
        $silent.Start()
        try
        {
            $answer = Send-Request "http://127.0.0.1:$($silent.LocalEndpoint.Port)/v1/users" -More @{ TimeoutSeconds = 1 }
        }
        finally { $silent.Stop() }
        $answer.StatusCode | Should -Be 0
        $answer.Exception | Should -Not -BeNullOrEmpty
    }

    It "Keeps older errors of other services" {
        try { Invoke-WebRequest -Uri "http://localhost:1/other" -ErrorAction Stop } catch { $null = $_ }
        $before = $Error.Count
        $null = Send-Request $nobody
        $Error.Count | Should -Be $before
    }

    It "Leaves the headers out of the reason when a request cannot be built" {
        $answer = Send-Request -More @{ Headers = @{ Authorization = "Bearer qzone`nqztwo" } }
        $answer.Exception.Message | Should -Not -BeNullOrEmpty
        Get-Seen @($answer.Exception | Format-List -Property * -Force) "" | Should -Not -Match "qzone|qztwo"
    }

    It "Method, address and result, but neither headers nor body: <case>" -ForEach @(
        @{ case = "HTTP 200"; status = 200; requests = 1 }
        @{ case = "HTTP 400"; status = 400; requests = 1 }
        @{ case = "HTTP 401"; status = 401; requests = 1 }
        @{ case = "HTTP 429 until it gives up"; status = 429; requests = 6 }
        @{ case = "HTTP 500"; status = 500; requests = 1 }
        @{ case = "no connection"; status = 0; requests = 0 }
    ) {
        $log = Join-Path $TestDrive "$([guid]::NewGuid()).log"
        $call = @{ Uri = "/pages/1"; Method = "PATCH"; Body = @{ text = "private words" }; FileName = $log }
        if ($status -eq 0)
        {
            $call.Uri = $nobody
            $call.APIKey = ConvertTo-SecureString -String $token -AsPlainText -Force
        }
        for ($count = 0; $count -lt $requests; $count++) { Add-NotionTestError -Status $status }

        $DebugPreference = "Continue"
        $streams = Invoke-NotionApiCall @call -Verbose -Debug -ErrorAction Continue *>&1
        $DebugPreference = "SilentlyContinue"

        $records = @($streams | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] })
        $records.Count | Should -Be ([int]($status -ne 200))
        $seen = Get-Seen $streams $log
        $seen | Should -Match "PATCH "
        $seen | Should -Not -Match $token
        $seen | Should -Not -Match "private words"
        $sent = @(Get-NotionTestRequest)
        $sent.Count | Should -Be $requests
        $sent | ForEach-Object { $_.Headers["Authorization"] | Should -BeExactly "Bearer $token" }
    }
}
