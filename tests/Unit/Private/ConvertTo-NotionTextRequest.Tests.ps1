BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'ConvertTo-NotionTextRequest' {
    It 'Should send <Name> as the text <Expected>' -ForEach @(
        @{ Name = 'a text'; Value = 'Avocado'; Expected = 'Avocado' }
        @{ Name = 'a number'; Value = 2025; Expected = '2025' }
        @{ Name = 'zero'; Value = 0; Expected = '0' }
        @{ Name = 'false'; Value = $false; Expected = 'False' }
        @{ Name = 'a rich text object'; Value = @{ type = 'text'; text = @{ content = 'Avocado' } }; Expected = 'Avocado' }
        @{ Name = 'a rich text without a type'; Value = @{ text = @{ content = 'Avocado' } }; Expected = 'Avocado' }
        @{ Name = 'several texts'; Value = @('A', 0, '', 'B'); Expected = 'A', '0', 'B' }
    ) {
        InModuleScope Notion -Parameters @{ Value = $Value; Expected = $Expected } {
            $request = @(ConvertTo-NotionTextRequest -Text $Value)
            $request.text.content | Should -Be $Expected
            $request.type | Select-Object -Unique | Should -Be 'text'
        }
    }

    It 'Should split a text that is longer than the API allows' {
        InModuleScope Notion {
            $request = @(ConvertTo-NotionTextRequest -Text ('x' * 2500))
            $request.ForEach({ $_.text.content.Length }) | Should -Be 2000, 500
        }
    }

    It 'Should write a date in the same way on every computer' {
        InModuleScope Notion {
            (ConvertTo-NotionTextRequest -Text ([datetime]::new(2026, 12, 26))).text.content | Should -Be '2026-12-26'
        }
    }

    It 'Should send nothing for <Name>' -ForEach @(
        @{ Name = 'null'; Value = $null }
        @{ Name = 'an empty text'; Value = '' }
        @{ Name = 'an empty array'; Value = @() }
    ) {
        InModuleScope Notion -Parameters @{ Value = $Value } {
            @(ConvertTo-NotionTextRequest -Text $Value) | Should -HaveCount 0
        }
    }

    It 'Should throw for an object that is no rich text' {
        InModuleScope Notion {
            { ConvertTo-NotionTextRequest -Text ([pscustomobject]@{ content = 'Avocado' }) } | Should -Throw
            { ConvertTo-NotionTextRequest -Text (Get-Process -Id $PID) } | Should -Throw
        }
    }
}
