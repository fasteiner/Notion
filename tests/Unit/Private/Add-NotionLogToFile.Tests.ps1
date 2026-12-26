BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "Add-NotionLogToFile" {
    BeforeEach {
        $script:log = Join-Path $TestDrive "$([guid]::NewGuid()).log"
        $script:level = $env:LEVEL
        $env:LEVEL = $null
    }
    AfterEach {
        $env:LEVEL = $script:level
        $global:logOFF = $null
    }

    It "Adds a line for each message and writes nothing to the console" {
        $shown = InModuleScope Notion -Parameters @{ log = $log } {
            "first", "sécond 🎉" | Add-NotionLogToFile -FileName $log -Level INFO 6>&1
        }
        $shown | Should -BeNullOrEmpty
        $lines = Get-Content -Path $log -Encoding utf8
        $lines.Count | Should -Be 2
        $lines[1] | Should -Match "INFO - sécond 🎉$"
    }

    It "Writes to the verbose stream without a file" {
        $shown = InModuleScope Notion { "hello" | Add-NotionLogToFile -Level WARN -Verbose 4>&1 }
        "$shown" | Should -Be "WARN - hello"
    }

    It "Writes a <Level> message only when LEVEL asks for it (<Wanted>)" -ForEach @(
        @{ Level = "DEBUG"; Wanted = $null; Lines = 0 }
        @{ Level = "DEBUG"; Wanted = "DEBUG"; Lines = 1 }
        @{ Level = "DEBUG"; Wanted = "VERBOSE"; Lines = 1 }
        @{ Level = "VERBOSE"; Wanted = "DEBUG"; Lines = 0 }
        @{ Level = "VERBOSE"; Wanted = "VERBOSE"; Lines = 1 }
        @{ Level = "ERROR"; Wanted = $null; Lines = 1 }
    ) {
        $env:LEVEL = $Wanted
        InModuleScope Notion -Parameters @{ log = $log; level = $Level } { "x" | Add-NotionLogToFile -FileName $log -Level $level }
        @(Get-Content -Path $log -ErrorAction Ignore).Count | Should -Be $Lines
    }

    It "Is silent when the log is off" {
        $global:logOFF = $true
        InModuleScope Notion -Parameters @{ log = $log } { "x" | Add-NotionLogToFile -FileName $log -Level ERROR }
        Test-Path $log | Should -BeFalse
    }
}
