BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'ConvertTo-NotionTemplateRequest' {
    BeforeAll { $id = 'a5da15f6-b853-455d-8827-f906fb52db2b' }

    It 'accepts <Case>' -ForEach @(
        @{ Case = 'an id'; Value = { $id } }
        @{ Case = 'an id without dashes'; Value = { $id -replace '-' } }
        @{ Case = 'a template'; Value = { [notion_template]::ConvertFromObject(@{ id = $id; name = 'default'; is_default = $true }) } }
        @{ Case = 'a page'; Value = { $page = [notion_page]::new(); $page.id = $id; $page } }
    ) {
        InModuleScope Notion -Parameters @{ Value = (& $Value); Id = $id } {
            param ($Value, $Id)
            $request = ConvertTo-NotionTemplateRequest -Value $Value
            $request.type | Should -Be 'template_id'
            $request.template_id -replace '-' | Should -Be ($Id -replace '-')
            $request.Keys | Should -Not -Contain 'timezone'
        }
    }

    It 'accepts the default template and a time zone' {
        InModuleScope Notion {
            $request = ConvertTo-NotionTemplateRequest -Value 'Default' -TimeZone 'Europe/Vienna'
            $request.type | Should -BeExactly 'default'
            $request.timezone | Should -Be 'Europe/Vienna'
            $request.Count | Should -Be 2
        }
    }

    It 'refuses <Case>' -ForEach @(
        @{ Case = 'the name of a template'; Value = 'Bug report' }
        @{ Case = 'several templates'; Value = @('a5da15f6-b853-455d-8827-f906fb52db2b', '9cc9ba9e-1ec1-4f7b-b9d9-7b4f3b8a1c11') }
        @{ Case = 'no template'; Value = @() }
        @{ Case = 'null'; Value = $null }
        @{ Case = 'an object without an id'; Value = @{ name = 'Bug' } }
    ) {
        InModuleScope Notion -Parameters @{ Value = $Value } {
            param ($Value)
            { ConvertTo-NotionTemplateRequest -Value $Value } | Should -Throw '*Get-NotionTemplate*'
        }
    }
}
