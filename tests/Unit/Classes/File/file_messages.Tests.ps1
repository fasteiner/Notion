BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

# The address of a file in Notion is signed: who has it can read the file.
Describe 'The messages when reading a file' {
    BeforeAll {
        $caption = @{ type = 'text'; text = @{ content = 'A'; link = @{ url = 'https://example.com' } }; plain_text = 'A'; annotations = @{ bold = $true; color = 'default' } }
        $hosted = @{ type = 'file'; name = 'a.png'; caption = @($caption); file = @{ url = 'https://files.example.com/a.png?signature=secret'; expiry_time = '2026-01-01T00:00:00.000Z' } }
        $external = @{ type = 'external'; name = 'a.png'; caption = @($caption); external = @{ url = 'https://files.example.com/a.png?signature=secret' } }
    }

    It 'Should neither warn nor show the address: <Type> in a <Block> block' -ForEach @(
        foreach ($block in 'image', 'file') { foreach ($type in 'hosted', 'external') { @{ Block = $block; Type = $type } } }
    ) {
        $file = Get-Variable -Name $Type -ValueOnly

        $output = & {
            $VerbosePreference = 'Continue'
            InModuleScope Notion -Parameters @{ Value = @{ object = 'block'; id = 'b1'; type = $Block; $Block = $file } } {
                param ($Value)
                $VerbosePreference = 'Continue'
                [notion_block]::ConvertFromObject($Value)
            }
        } 3>&1 4>&1

        $output | Where-Object { $_ -is [System.Management.Automation.WarningRecord] } | Should -BeNullOrEmpty
        @($output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] }).Message -join "`n" | Should -Not -Match 'signature=secret'
        @($output | Where-Object { $_.type -eq $Block }) | Should -HaveCount 1
    }
}
