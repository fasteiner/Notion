# Each check in a PowerShell of its own: loading and unloading here would change the module for the other tests.
Describe 'Loading and unloading the module' {
    BeforeAll {
        $manifest = (Get-ChildItem -Path "$PSScriptRoot/../../output/module/Notion" -Filter 'Notion.psd1' -Recurse |
                Sort-Object -Property LastWriteTime | Select-Object -Last 1).FullName

        function Invoke-InNewShell
        {
            param ([Parameter(Mandatory = $true)][string]$Code)

            $setUp = "`$ErrorActionPreference = 'Stop'; `$manifest = '$manifest'; "
            $output = pwsh -NoProfile -NonInteractive -Command ($setUp + $Code) 2>&1
            if ($LASTEXITCODE) { throw "$output" }
            @($output).ForEach({ "$_" })
        }
    }

    It 'Should write nothing when it is imported, imported again and removed' {
        Invoke-InNewShell -Code 'Import-Module $manifest; Import-Module $manifest -Force; Remove-Module Notion' |
            Should -BeNullOrEmpty
    }

    It 'Should make every class known by its name' {
        Invoke-InNewShell -Code 'Import-Module $manifest; [notion_page].Name; [notion_block].Name; [rich_text].Name' |
            Should -Be 'notion_page', 'notion_block', 'rich_text'
    }

    It 'Should take the classes away again when it is removed' {
        Invoke-InNewShell -Code 'Import-Module $manifest; Remove-Module Notion; [bool]("notion_page" -as [type])' |
            Should -Be 'False'
    }

    It 'Should load beside a copy from another folder, and the newest import wins' {
        $code = '
            $copy = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid())
            Copy-Item (Split-Path $manifest) $copy -Recurse
            try
            {
                Import-Module $manifest
                $first = [psobject].Assembly.GetType("System.Management.Automation.TypeAccelerators")::Get["notion_page"]
                Import-Module (Join-Path $copy "Notion.psd1")
                $second = [psobject].Assembly.GetType("System.Management.Automation.TypeAccelerators")::Get["notion_page"]
                "new class: $(-not [object]::ReferenceEquals($first, $second))"
                Get-Module Notion | Where-Object ModuleBase -NE (Get-Item $copy).FullName | Remove-Module
                $left = [psobject].Assembly.GetType("System.Management.Automation.TypeAccelerators")::Get["notion_page"]
                "still there: $([object]::ReferenceEquals($second, $left))"
            }
            finally { Remove-Item $copy -Recurse -Force }'
        Invoke-InNewShell -Code $code | Should -Be 'new class: True', 'still there: True'
    }

    It 'Should not replace a type that is not its own' {
        $code = '
            $accelerators = [psobject].Assembly.GetType("System.Management.Automation.TypeAccelerators")
            $accelerators::Add("notion_page", [string])
            try { Import-Module $manifest } catch { $_.FullyQualifiedErrorId.Split(",")[0] }
            $accelerators::Get["notion_page"].Name'
        Invoke-InNewShell -Code $code | Should -Be 'TypeAcceleratorAlreadyExists', 'String'
    }
}
