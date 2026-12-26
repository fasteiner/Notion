BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Confirm-NotionHighImpact' {
    BeforeEach {
        # Stands for $PSCmdlet: counts the questions and answers them
        $cmdlet = [pscustomobject]@{ Asked = 0; Processed = 0; Reply = $true; All = $false }
        $cmdlet | Add-Member -MemberType ScriptMethod -Name ShouldProcess -Value { $this.Processed++; $true }
        $cmdlet | Add-Member -MemberType ScriptMethod -Name ShouldContinue -Value {
            if ($args[2].Value) { return $true }
            if ($args[3].Value) { return $false }
            $this.Asked++
            if ($this.All) { if ($this.Reply) { $args[2].Value = $true } else { $args[3].Value = $true } }
            $this.Reply
        }
    }

    It 'Should ask and return the answer (<_>)' -ForEach $true, $false {
        $cmdlet.Reply = $_

        InModuleScope Notion -Parameters @{ Cmdlet = $cmdlet } {
            Confirm-NotionHighImpact -Cmdlet $Cmdlet -Target 'Page p1' -Action 'Delete all blocks' -Answer @{}
        } | Should -Be $_

        $cmdlet.Asked | Should -Be 1
    }

    It 'Should ask only once after an answer for all (<_>)' -ForEach $true, $false {
        $cmdlet.Reply = $_
        $cmdlet.All = $true

        $result = InModuleScope Notion -Parameters @{ Cmdlet = $cmdlet } {
            $answer = @{}
            1..3 | ForEach-Object { Confirm-NotionHighImpact -Cmdlet $Cmdlet -Target "Page p$_" -Action 'Delete all blocks' -Answer $answer }
        }

        $result | Should -Be $_, $_, $_
        $cmdlet.Asked | Should -Be 1
    }

    It 'Should follow -WhatIf and -Confirm:$false of the calling command' {
        InModuleScope Notion {
            function Test-Caller
            {
                [CmdletBinding(SupportsShouldProcess = $true)]
                param ()
                Confirm-NotionHighImpact -Cmdlet $PSCmdlet -Target 'Page p1' -Action 'Delete all blocks' -Answer @{}
            }
            Test-Caller -WhatIf | Should -BeFalse
            Test-Caller -Confirm:$false | Should -BeTrue
        }
    }
}
