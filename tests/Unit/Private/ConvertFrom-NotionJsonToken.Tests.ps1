BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "ConvertFrom-NotionJsonToken" {
    It "Warns when two names differ in upper and lower case only, and keeps the first" {
        $value = InModuleScope Notion {
            ConvertFrom-NotionJsonToken -Token ([Newtonsoft.Json.Linq.JToken]::Parse('{"Name":1,"name":2}')) -WarningVariable said -WarningAction SilentlyContinue
            $script:said = $said
        }
        $value.Name | Should -Be 1
        InModuleScope Notion { $script:said } | Should -Match "'name'"
    }

    It "Returns a list with one entry as a list" {
        $value = InModuleScope Notion { ConvertFrom-NotionJsonToken -Token ([Newtonsoft.Json.Linq.JToken]::Parse('[7]')) }
        , $value | Should -BeOfType [array]
        $value | Should -Be 7
    }
}
