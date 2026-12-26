BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "Join-NotionQueryString" {
    It "Leaves an address without parameters alone" {
        InModuleScope Notion { Join-NotionQueryString -Uri "https://a.b/c" -Parameter @{ empty = $null } } | Should -BeExactly "https://a.b/c"
    }

    It "Joins with &, repeats arrays and escapes names and values" {
        $address = InModuleScope Notion {
            Join-NotionQueryString -Uri "https://a.b/c" -Parameter ([ordered]@{ p = "x & y", "a%3Bc"; "n[]" = 5; umlaut = "ä" })
        }
        $address | Should -BeExactly "https://a.b/c?p=x%20%26%20y&p=a%253Bc&n%5B%5D=5&umlaut=%C3%A4"
    }

    It "Adds to the parameters that are there" {
        InModuleScope Notion { Join-NotionQueryString -Uri "https://a.b/c?d=e" -Parameter @{ f = "g" } } | Should -BeExactly "https://a.b/c?d=e&f=g"
    }
}
