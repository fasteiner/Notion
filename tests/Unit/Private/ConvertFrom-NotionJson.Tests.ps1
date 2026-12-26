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

    It "Keeps names that one PowerShell object cannot hold: <case>" -ForEach @(
        @{ case = "upper and lower case"; json = '{"a":{"Name":{"type":"title"},"name":{"type":"number"},"NAME":[1]}}'; names = "NAME", "Name", "name" }
        @{ case = "an empty name"; json = '{"a":{"x":1,"":{"type":"number"}}}'; names = "", "x" }
        @{ case = "with a property called Keys"; json = '{"a":{"Keys":{"type":"title"},"Count":1,"c1":2,"C1":3}}'; names = "Keys", "Count", "c1", "C1" }
    ) {
        $value = InModuleScope Notion -Parameters $_ { ConvertFrom-NotionJson -Json $json -WarningVariable said; $script:said = $said }
        InModuleScope Notion { $script:said } | Should -BeNullOrEmpty
        $value | Should -BeOfType [pscustomobject]
        @($value.a.get_Keys()).Count | Should -Be $names.Count
        foreach ($name in $names) { $value.a.ContainsKey($name) | Should -BeTrue }
        $again = InModuleScope Notion -Parameters @{ json = $value | ConvertTo-Json -Depth 5 } { ConvertFrom-NotionJson -Json $json }
        @($again.a.get_Keys()).Count | Should -Be $names.Count
    }

    It "Reads a <kind> whose properties differ in upper and lower case only" -ForEach @(
        @{ kind = "database"; class = "notion_database"; title = '{"id":"t","name":"C1","type":"title","title":{}}'; number = '{"id":"n","name":"c1","type":"number","number":{"format":"number"}}' }
        @{ kind = "page"; class = "notion_page"; title = '{"id":"t","type":"title","title":[]}'; number = '{"id":"n","type":"number","number":7}' }
    ) {
        $properties = InModuleScope Notion -Parameters $_ {
            $answer = ConvertFrom-NotionJson -Json ('{"object":"' + $kind + '","id":"1","parent":{"type":"page_id","page_id":"p"},"properties":{"C1":' + $title + ',"c1":' + $number + '}}')
            (ConvertTo-NotionObject -InputObject $answer).properties
        }
        $properties.Count | Should -Be 2
        $properties["C1"].id | Should -Be "t"
        $properties["c1"].id | Should -Be "n"
        $sent = $properties | ConvertTo-Json -Depth 10 | ConvertFrom-Json -AsHashtable
        $sent.Keys | Should -HaveCount 2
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
