<#
    The build modules come with the key of the PowerShell Gallery into one process, so each has a
    fixed version and none is fetched that RequiredModules.psd1 does not name.
#>
Describe 'The modules of the build' {
    BeforeDiscovery {
        $root = "$PSScriptRoot/../.." | Convert-Path
        $required = Import-PowerShellDataFile -Path "$root/RequiredModules.psd1"
        $requiredCases = $required.Keys.ForEach({ @{ Name = $_; Version = $required[$_] } })
        # Fetched before the others, with the versions of Resolve-Dependency.psd1.
        $bootstrap = 'PowerShellGet', 'Microsoft.PowerShell.PSResourceGet'
        $presentCases = (Get-ChildItem -Path "$root/output/RequiredModules" -Directory).ForEach({ @{ Name = $_.Name; Path = $_.FullName } }).Where({ $_.Name -notin $bootstrap })
    }

    It 'Should have a fixed version: <Name>' -ForEach $requiredCases {
        $Version | Should -Match '^\d+(\.\d+)+(-[a-z0-9]+)?$'
    }

    It 'Should be named with the version that is there: <Name>' -ForEach $presentCases {
        $required = Import-PowerShellDataFile -Path "$PSScriptRoot/../../RequiredModules.psd1"
        $key = $required.Keys.Where({ $_ -eq $Name })
        $key | Should -Not -BeNullOrEmpty -Because "$Name was fetched, but RequiredModules.psd1 does not name it"

        $versions = @((Get-ChildItem -Path $Path -Directory).Name)
        $versions | Should -HaveCount 1
        ($required["$key"] -replace '-.*$') | Should -Be $versions[0]
    }
}
