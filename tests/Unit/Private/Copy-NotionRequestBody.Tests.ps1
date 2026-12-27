BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "Copy-NotionRequestBody" {
    It "Copies a hashtable and leaves the original alone" {
        $original = @{ query = "x"; empty = $null }
        $copy = InModuleScope Notion -Parameters @{ body = $original } { Copy-NotionRequestBody -Body $body }
        $copy["more"] = 1
        $copy["query"] | Should -Be "x"
        $copy.Contains("empty") | Should -BeTrue
        $original.Keys | Should -Not -Contain "more"
    }

    It "Copies the properties of an object" {
        $copy = InModuleScope Notion { Copy-NotionRequestBody -Body ([pscustomobject]@{ query = "x" }) }
        $copy["query"] | Should -Be "x"
    }

    It "Returns an empty dictionary for nothing" {
        (InModuleScope Notion { Copy-NotionRequestBody -Body $null }).Count | Should -Be 0
    }
}
