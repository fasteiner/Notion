<#
    What every public command keeps to (docs/architecture.md). Commands that did not when this test
    came are listed in known-gaps.psd1.
#>
BeforeDiscovery {
    Import-Module "$PSScriptRoot/../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
    $knownGaps = Import-PowerShellDataFile -Path "$PSScriptRoot/known-gaps.psd1"

    # An alias of a command is no command of its own.
    $commands = Get-Command -Module Notion -CommandType Function | ForEach-Object {
        $name = $_.Name
        @{
            Name    = $name
            Command = $_
            Gaps    = @($knownGaps.Keys.Where({ $knownGaps[$_] -is [array] -and $knownGaps[$_] -contains $name }))
        }
    }
}

Describe 'The conventions of a public command' -Tag 'TestQuality' {
    BeforeAll {
        # Verbs that change something in Notion. New- does when the command calls the API.
        # Whether a command reaches the API, itself or through other functions of the module.
        function Test-CallsApi
        {
            param ([string]$Name, [string[]]$Seen = @())

            if ($Name -eq 'Invoke-NotionApiCall') { return $true }
            $function = & (Get-Module -Name Notion | Select-Object -Last 1) { Get-Command -Name $args[0] -CommandType Function -ErrorAction Ignore } $Name
            if (-not $function -or $Name -in $Seen) { return $false }
            $calls = $function.ScriptBlock.Ast.FindAll({ $args[0] -is [System.Management.Automation.Language.CommandAst] }, $true)
            foreach ($call in $calls)
            {
                $called = $call.GetCommandName()
                if ($called -like '*-Notion*' -and (Test-CallsApi -Name $called -Seen ($Seen + $Name))) { return $true }
            }
            return $false
        }

        $changing = 'Add', 'Clear', 'Edit', 'Move', 'Remove', 'Restore', 'Send', 'Set', 'Update'
    }

    It 'Should name what it returns: <Name>' -ForEach $commands {
        Assert-NotionGap -Gap 'OutputType' -Gaps $Gaps -Name $Name -Test {
            $Command.OutputType | Should -Not -BeNullOrEmpty -Because 'a command declares [OutputType()]'
        }
    }

    It 'Should support -WhatIf when it changes something: <Name>' -ForEach $commands {
        $callsApi = Test-CallsApi -Name $Name
        if ($Command.Verb -in $changing -or ($Command.Verb -eq 'New' -and $callsApi))
        {
            Assert-NotionGap -Gap 'WhatIf' -Gaps $Gaps -Name $Name -Test {
                $Command.Parameters.ContainsKey('WhatIf') | Should -BeTrue -Because 'it changes something in Notion'
                $Command.ScriptBlock.ToString() | Should -Match '\.ShouldProcess\('
            }
        }
    }

    It 'Should write parameters in PascalCase: <Name>' -ForEach $commands {
        Assert-NotionGap -Gap 'ParameterName' -Gaps $Gaps -Name $Name -Test {
            $common = [System.Management.Automation.PSCmdlet]::CommonParameters +
            [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
            $own = $Command.Parameters.Keys.Where({ $_ -notin $common })
            $own.Where({ $_ -cnotmatch '^[A-Z][A-Za-z0-9]*$' }) | Should -BeNullOrEmpty
        }
    }

    It 'Should write nothing to the console: <Name>' -ForEach $commands {
        Assert-NotionGap -Gap 'WriteHost' -Gaps $Gaps -Name $Name -Test {
            $Command.ScriptBlock.ToString() | Should -Not -Match '\bWrite-Host\b' -Because 'Write-Verbose can be turned off'
        }
    }
}
