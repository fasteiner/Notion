<#
    What the tests share: the built module, a Notion of our own to answer them, and an own page
    in a real workspace for the few live tests.

    Unit test without a token (a local web server answers, so errors and headers are real):

        BeforeDiscovery {
            Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
            Import-NotionTestModule
        }
        Describe 'Get-NotionPage' {
            BeforeAll { Start-NotionTestServer }
            AfterAll { Stop-NotionTestServer }
            BeforeEach { Clear-NotionTestServer }

            It 'reads the page' {
                Add-NotionTestResponse -Body @{ object = 'page'; id = 'p1' }
                (Get-NotionPage -PageId 'p1').id | Should -Be 'p1'
                (Get-NotionTestRequest).Path | Should -Be '/v1/pages/p1'
            }
        }

    Live test (skipped without NOTION_BEARER_TOKEN and NOTION_TEST_PARENT):

        Describe 'Blocks' -Tag 'Integration' -Skip:(-not (Test-NotionLive)) {
            BeforeAll { $page = New-NotionTestPage }
            AfterAll { Remove-NotionTestPage }
        }
#>

$script:server = $null
$script:livePage = $null
$script:liveUri = 'https://api.notion.com/v1'

function Import-NotionTestModule
{
    # The module as ./build.ps1 -Tasks build made it, the newest one.
    $root = Join-Path -Path $PSScriptRoot -ChildPath '../../output/module/Notion'
    $manifest = Get-ChildItem -Path $root -Filter 'Notion.psd1' -Recurse -ErrorAction SilentlyContinue |
        Sort-Object -Property LastWriteTime | Select-Object -Last 1
    if (-not $manifest)
    {
        throw "No built module below $root. Run ./build.ps1 -Tasks build first."
    }
    Remove-Module -Name Notion -Force -ErrorAction SilentlyContinue
    $null = Import-Module -Name $manifest.FullName -Force -Global -ErrorAction Stop
}

function Set-NotionTestConnection
{
    # The connection as Connect-Notion keeps it, without asking the API.
    param ([string]$Uri, [string]$Token)

    # Other test files import the module too: every loaded copy gets the connection.
    foreach ($module in Get-Module -Name Notion)
    {
        & $module {
            param ($Uri, $Token)
            $script:NotionApiUri = $Uri
            $script:NotionAPIVersion = '2022-06-28'
            $script:NotionAPIKey = if ($Token) { ConvertTo-SecureString -String $Token -AsPlainText -Force }
        } $Uri $Token
    }
}

function Start-NotionTestServer
{
    <#
        Starts a web server on this machine and connects the module to it. It answers with what
        Add-NotionTestResponse queued, in that order, and keeps every request.
    #>
    param ([string]$Token = 'not-a-real-token')

    Stop-NotionTestServer
    for ($try = 1; -not $listener.IsListening; $try++)
    {
        $port = Get-Random -Minimum 20000 -Maximum 60000
        $listener = [System.Net.HttpListener]::new()
        $listener.Prefixes.Add("http://localhost:$port/")
        try { $listener.Start() } catch { if ($try -ge 10) { throw } }
    }
    $script:server = @{
        Listener  = $listener
        Uri       = "http://localhost:$port/v1"
        Responses = [System.Collections.Concurrent.ConcurrentQueue[object]]::new()
        Requests  = [System.Collections.Concurrent.ConcurrentQueue[object]]::new()
        Shell     = [powershell]::Create()
    }
    $null = $script:server.Shell.AddScript({
            param ($listener, $responses, $requests)

            while ($listener.IsListening)
            {
                try { $context = $listener.GetContext() } catch { return }
                $request = $context.Request
                $bytes = [System.IO.MemoryStream]::new()
                $request.InputStream.CopyTo($bytes)
                $headers = @{}
                foreach ($name in $request.Headers.AllKeys) { $headers[$name] = $request.Headers[$name] }
                $requests.Enqueue([pscustomobject]@{
                        Method  = $request.HttpMethod
                        Path    = $request.Url.AbsolutePath
                        Query   = $request.Url.Query
                        Headers = $headers
                        Bytes   = $bytes.ToArray()
                    })
                $answer = $null
                if (-not $responses.TryDequeue([ref]$answer))
                {
                    $text = '{"object":"error","status":501,"code":"test","message":"No response queued for this request"}'
                    $answer = @{ Status = 501; Headers = @{}; Text = $text }
                }
                $response = $context.Response
                try
                {
                    $response.StatusCode = $answer.Status
                    $response.ContentType = 'application/json; charset=utf-8'
                    foreach ($name in $answer.Headers.Keys) { $response.Headers[$name] = [string]$answer.Headers[$name] }
                    $out = [System.Text.Encoding]::UTF8.GetBytes($answer.Text)
                    $response.ContentLength64 = $out.Length
                    $response.OutputStream.Write($out, 0, $out.Length)
                }
                catch { $null = $_ } # the caller has gone
                finally { $response.Close() }
            }
        }).AddArgument($listener).AddArgument($script:server.Responses).AddArgument($script:server.Requests)
    $null = $script:server.Shell.BeginInvoke()
    Set-NotionTestConnection -Uri $script:server.Uri -Token $Token
}

function Add-NotionTestResponse
{
    # -Body: an object, or JSON as text (an example of the Notion documentation, say).
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [object]$Body,
        [int]$Status = 200,
        [hashtable]$Headers = @{}
    )

    if (-not $script:server) { throw 'Start-NotionTestServer first.' }
    $text = if ($Body -is [string]) { $Body } else { $Body | ConvertTo-Json -Depth 30 -EnumsAsStrings }
    $script:server.Responses.Enqueue(@{ Status = $Status; Headers = $Headers; Text = $text })
}

function Add-NotionTestError
{
    # An error as Notion sends it.
    param (
        [Parameter(Mandatory = $true)][int]$Status,
        [string]$Code = 'validation_error',
        [string]$Message = 'Test error',
        [hashtable]$Headers = @{}
    )

    $body = @{ object = 'error'; status = $Status; code = $Code; message = $Message }
    Add-NotionTestResponse -Status $Status -Headers $Headers -Body $body
}

function Add-NotionTestList
{
    # One page of a list; -NextCursor: there is more.
    param ([object[]]$Results = @(), [string]$NextCursor)

    Add-NotionTestResponse -Body @{
        object      = 'list'
        results     = @($Results)
        has_more    = [bool]$NextCursor
        next_cursor = if ($NextCursor) { $NextCursor }
    }
}

function Get-NotionTestRequest
{
    # What the module sent: Method, Path, Query, Headers, Bytes, Text and Body (from the JSON).
    foreach ($request in $script:server.Requests.ToArray())
    {
        $text = [System.Text.Encoding]::UTF8.GetString($request.Bytes)
        $request | Select-Object -Property *,
        @{ Name = 'Text'; Expression = { $text } },
        @{ Name = 'Body'; Expression = { if ($text) { $text | ConvertFrom-Json -NoEnumerate } } }
    }
}

function Clear-NotionTestServer
{
    # Forget the queued responses and the requests (BeforeEach).
    $script:server.Responses.Clear()
    $script:server.Requests.Clear()
}

function Invoke-NotionTestScript
{
    <#
        Runs code the way a script without try does, and returns its errors as texts. Pester runs a test within try,
        and so does Should -Throw: there every error ends the whole statement. In a script, some errors end only the
        inner command, and the statement goes on with $null. The code knows only global variables.
    #>
    param ([Parameter(Mandatory = $true)][string]$Code)

    $shell = [powershell]::Create('CurrentRunspace')
    try
    {
        $null = $shell.AddScript($Code).Invoke()
    }
    catch
    {
        "$_"
    }
    finally
    {
        $shell.Streams.Error.ForEach({ "$_" })
        $shell.Dispose()
    }
}

function Stop-NotionTestServer
{
    if (-not $script:server) { return }
    $script:server.Listener.Close()
    $script:server.Shell.Dispose()
    $script:server = $null
    if (Get-Module -Name Notion) { Set-NotionTestConnection }
}

function Test-NotionLive
{
    # NOTION_TEST_PARENT: id of a page the integration sees; the tests' own pages go below it.
    return [bool]($env:NOTION_BEARER_TOKEN -and $env:NOTION_TEST_PARENT)
}

function Invoke-NotionLive
{
    # Notion without the module under test, so a broken module never leaves a page behind.
    param ([string]$Method, [string]$Path, [hashtable]$Body)

    Start-Sleep -Milliseconds 400 # Notion allows three requests a second on average
    $request = @{
        Method            = $Method
        Uri               = "$script:liveUri$Path"
        Headers           = @{ Authorization = "Bearer $env:NOTION_BEARER_TOKEN"; 'Notion-Version' = '2022-06-28' }
        ContentType       = 'application/json; charset=utf-8'
        MaximumRetryCount = 3
        RetryIntervalSec  = 5
    }
    if ($Body) { $request.Body = $Body | ConvertTo-Json -Depth 30 }
    Invoke-RestMethod @request
}

function Connect-NotionLive
{
    # Connects the module to the real Notion.
    Set-NotionTestConnection -Uri $script:liveUri -Token $env:NOTION_BEARER_TOKEN
}

function New-NotionTestPage
{
    <#
        Makes an own page with a unique name below NOTION_TEST_PARENT, connects the module to
        Notion and returns the page. Everything a test makes belongs below this page:
        Remove-NotionTestPage (AfterAll, it runs after a failed test too) trashes it as a whole.
    #>
    $name = 'pester-{0:yyyyMMdd-HHmmss}-{1:x6}' -f (Get-Date), (Get-Random -Maximum 0xffffff)
    $script:livePage = Invoke-NotionLive -Method POST -Path '/pages' -Body @{
        parent     = @{ page_id = $env:NOTION_TEST_PARENT }
        properties = @{ title = @{ title = @(@{ text = @{ content = $name } }) } }
    }
    Connect-NotionLive
    return $script:livePage
}

function Remove-NotionTestPage
{
    if ($script:livePage)
    {
        $null = Invoke-NotionLive -Method PATCH -Path "/pages/$($script:livePage.id)" -Body @{ in_trash = $true }
        $script:livePage = $null
    }
    if (Get-Module -Name Notion) { Set-NotionTestConnection }
}

function Assert-NotionGap
{
    # Runs a quality test, unless its gap is listed in tests/QA/known-gaps.psd1. A listed gap may stay;
    # once it is closed, a warning says to take it off the list.
    param (
        [Parameter(Mandatory = $true)][string]$Gap,
        [AllowEmptyCollection()][AllowNull()][string[]]$Gaps,
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][scriptblock]$Test
    )

    if ($Gap -notin $Gaps)
    {
        & $Test
        return
    }
    $closed = $true
    try { $null = & $Test } catch { $closed = $false }
    if ($closed)
    {
        Write-Warning "$Name has no gap '$Gap' any more: take it off tests/QA/known-gaps.psd1"
    }
}

Export-ModuleMember -Function *-Notion*
