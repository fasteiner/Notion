# Import Pester (test framework) – the module under test is imported in BeforeDiscovery
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop
}

Describe "Get-NotionDatabaseEntry" {
    BeforeEach {
        $global:notionTestSent = [System.Collections.Generic.List[object]]::new()
        $global:notionTestResponse = @(
            @{ object = "page"; id = "11111111-1111-1111-1111-111111111111"; parent = @{ type = "workspace"; workspace = $true }; properties = @{} }
            @{ object = "database"; id = "22222222-2222-2222-2222-222222222222"; parent = @{ type = "workspace"; workspace = $true }; properties = @{}; title = @(); description = @() }
        )
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall {
            $global:notionTestSent.Add(@{ method = $method; uri = $uri; body = ($body | ConvertTo-Json -Depth 20 -Compress); first = $first })
            return $global:notionTestResponse
        }
    }

    AfterAll {
        Remove-Variable -Name notionTestSent, notionTestResponse -Scope Global -ErrorAction Ignore
    }

    It "Should query the database and return pages and databases" {
        $result = Get-NotionDatabaseEntry -DatabaseId "abc"
        $result.ForEach({ $_.GetType().Name }) | Should -Be @("notion_page", "notion_database")
        $result[0].id | Should -Be "11111111-1111-1111-1111-111111111111"

        $global:notionTestSent.Count | Should -Be 1
        $global:notionTestSent[0].method | Should -Be "POST"
        $global:notionTestSent[0].uri | Should -BeExactly "/databases/abc/query"
        $global:notionTestSent[0].body | Should -BeExactly "{}"
        $global:notionTestSent[0].first | Should -BeNullOrEmpty
    }

    It "Should send filter and sorts, the first sort first" {
        $filter = New-NotionFilter "Done" checkbox equals $false
        Get-NotionDatabaseEntry "abc" -Filter $filter -Sort (New-NotionSort "Due" -Descending), "Name"

        $sent = $global:notionTestSent[0].body | ConvertFrom-Json
        $sent.filter | ConvertTo-Json -Compress | Should -BeExactly '{"property":"Done","checkbox":{"equals":false}}'
        $sent.sorts | ConvertTo-Json -Compress | Should -BeExactly '[{"property":"Due","direction":"descending"},{"property":"Name","direction":"ascending"}]'
    }

    It "Should send a single sort as a list" {
        Get-NotionDatabaseEntry "abc" -Sort "Name"
        $global:notionTestSent[0].body | Should -BeExactly '{"sorts":[{"property":"Name","direction":"ascending"}]}'
    }

    It "Should take a filter in the format of the API" {
        Get-NotionDatabaseEntry "abc" -Filter @{ property = "Done"; checkbox = @{ equals = $true } }
        $global:notionTestSent[0].body | Should -BeExactly '{"filter":{"property":"Done","checkbox":{"equals":true}}}'
    }

    It "Should ask for single properties and encode names and ids once" {
        Get-NotionDatabaseEntry "abc" -Property "title", "Due date", "a:b", "%3AUPp"
        $global:notionTestSent[0].uri | Should -BeExactly "/databases/abc/query?filter_properties=title&filter_properties=Due%20date&filter_properties=a%3Ab&filter_properties=%253AUPp"
    }

    It "Should pass on the number of entries" {
        Get-NotionDatabaseEntry "abc" -First 250
        $global:notionTestSent[0].first | Should -Be 250
    }

    It "Should refuse a number of entries below 1" {
        { Get-NotionDatabaseEntry "abc" -First 0 } | Should -Throw
        $global:notionTestSent.Count | Should -Be 0
    }

    It "Should take ids and databases from the pipeline" {
        "abc", [pscustomobject]@{ object = "database"; id = "def" } | Get-NotionDatabaseEntry
        $global:notionTestSent.uri | Should -Be @("/databases/abc/query", "/databases/def/query")
    }

    It "Should send nothing with a wrong filter" {
        { Get-NotionDatabaseEntry "abc" -Filter "Done" } | Should -Throw "*New-NotionFilter*"
        $global:notionTestSent.Count | Should -Be 0
    }

    It "Should return nothing when nothing matches" {
        $global:notionTestResponse = @()
        Get-NotionDatabaseEntry "abc" | Should -BeNullOrEmpty
    }

    It "Should pass on an error of the call" {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { throw "no connection" }
        { Get-NotionDatabaseEntry "abc" } | Should -Throw "*no connection*"
    }
}
