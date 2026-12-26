BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "Invoke-NotionQuietly" {
    It "Returns the output, with the functions of the module" {
        InModuleScope Notion {
            Invoke-NotionQuietly -ScriptBlock { param ($uri, $more) Join-NotionQueryString -Uri $uri -Parameter $more } -ArgumentList "/a", @{ b = 1 }
        } | Should -BeExactly "/a?b=1"
    }

    It "Returns a failure and leaves `$Error and -ErrorVariable alone: <case>" -ForEach @(
        @{ case = "throw"; block = { throw "no" } }
        @{ case = ".NET"; block = { [int]::Parse("no") } }
        @{ case = "Write-Error"; block = { Write-Error "no" } }
    ) {
        $Error.Clear()
        Write-Error "An older error" -ErrorAction SilentlyContinue
        $result = InModuleScope Notion -Parameters @{ block = $block } {
            Invoke-NotionQuietly -ScriptBlock $block -ErrorVariable failed
            $script:failed = $failed
        }
        $result | Should -BeOfType [System.Management.Automation.ErrorRecord]
        "$result" | Should -Match "no"
        InModuleScope Notion { $script:failed.Count } | Should -Be 0
        $Error.Count | Should -Be 1
        "$($Error[0])" | Should -Be "An older error"
    }
}
