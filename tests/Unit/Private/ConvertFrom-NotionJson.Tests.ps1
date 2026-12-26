BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "ConvertFrom-NotionJson" {
    It "Leaves the text <text> as it is" -ForEach @(
        @{ text = "2026-09-15T09:00:00.000+02:00" }
        @{ text = "2026-09-15" }
        @{ text = "2026-09-15T09:00:00.000Z" }
        @{ text = "Zoë 🎉" }
    ) {
        $value = InModuleScope Notion -Parameters $_ { ConvertFrom-NotionJson -Json (@{ a = $text } | ConvertTo-Json) }
        $value.a | Should -BeOfType [string]
        $value.a | Should -BeExactly $text
    }

    It "Reads objects, lists, numbers and empty values like ConvertFrom-Json" {
        $json = '{"o":{"n":null,"b":true},"l":[1,[2.5],[]],"one":[{"x":1}],"empty":{},"text":""}'
        $value = InModuleScope Notion -Parameters @{ json = $json } { ConvertFrom-NotionJson -Json $json }
        $value | ConvertTo-Json -Depth 9 -Compress | Should -BeExactly $json
        $value.PSObject.Properties.Name | Should -Contain "o"
        $value.o.PSObject.Properties.Name | Should -Contain "n"
        , $value.one | Should -BeOfType [array]
        $value.l[0] | Should -BeOfType [long]
        $value.l[1][0] | Should -BeOfType [double]
    }

    It "Keeps properties named like members of an object" {
        $value = InModuleScope Notion { ConvertFrom-NotionJson -Json '{"Count":3,"Keys":"k","Length":1}' }
        $value.PSObject.Properties["Count"].Value | Should -Be 3
        $value.PSObject.Properties["Keys"].Value | Should -Be "k"
    }

    It "Warns when two names differ in upper and lower case only, and keeps the first" {
        $value = InModuleScope Notion {
            ConvertFrom-NotionJson -Json '{"Name":1,"name":2}' -WarningVariable said -WarningAction SilentlyContinue
            $script:said = $said
        }
        $value.Name | Should -Be 1
        InModuleScope Notion { $script:said } | Should -Match "'name'"
    }

    It "Throws when the text is no complete JSON: <text>" -ForEach @(
        @{ text = "<html>" }
        @{ text = '{"a":[1,2' }
        @{ text = '{"a":1' }
        @{ text = " " }
    ) {
        { InModuleScope Notion -Parameters $_ { ConvertFrom-NotionJson -Json $text } } | Should -Throw
    }
}
