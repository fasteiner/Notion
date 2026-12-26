# Import Pester (test framework) – the module under test is imported in BeforeDiscovery
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop
}

Describe "Search-Notion" {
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

    It "Should search everything without parameters" {
        $result = Search-Notion
        $result.ForEach({ $_.GetType().Name }) | Should -Be @("notion_page", "notion_database")
        $global:notionTestSent.Count | Should -Be 1
        $global:notionTestSent[0].method | Should -Be "POST"
        $global:notionTestSent[0].uri | Should -BeExactly "/search"
        $global:notionTestSent[0].body | Should -BeExactly "{}"
    }

    It "Should send the query, also as -Title and from the pipeline" {
        Search-Notion "Notes"
        Search-Notion -Title "Notes"
        "Notes" | Search-Notion
        $global:notionTestSent.body | Should -Be @('{"query":"Notes"}', '{"query":"Notes"}', '{"query":"Notes"}')
    }

    It "Should search only <Type>" -ForEach @(@{ Type = "Page"; Value = "page" }, @{ Type = "Database"; Value = "database" }) {
        Search-Notion -Type $Type
        $sent = ($global:notionTestSent[0].body | ConvertFrom-Json).filter
        $sent.property | Should -BeExactly "object"
        $sent.value | Should -BeExactly $Value
    }

    It "Should sort by the time of the last edit" {
        Search-Notion -SortDirection Descending
        $global:notionTestSent[0].body | Should -BeExactly '{"sort":{"timestamp":"last_edited_time","direction":"descending"}}'
    }

    It "Should pass on the number of results" {
        Search-Notion -First 5
        $global:notionTestSent[0].first | Should -Be 5
    }

    It "Should refuse another type" {
        { Search-Notion -Type "Block" } | Should -Throw
        $global:notionTestSent.Count | Should -Be 0
    }

    It "Should return nothing when nothing is found" {
        $global:notionTestResponse = @()
        Search-Notion "missing" | Should -BeNullOrEmpty
    }

    It "Should pass on an error of the call" {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { throw "no connection" }
        { Search-Notion } | Should -Throw "*no connection*"
    }
}
