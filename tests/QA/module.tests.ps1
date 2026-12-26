BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../.." | Convert-Path

    <#
        If the QA tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }

    $script:moduleName = $ProjectName

    Remove-Module -Name $script:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Get-Module -Name $script:moduleName -ListAvailable |
        Select-Object -First 1 |
            Import-Module -Force -ErrorAction Stop -PassThru
}

BeforeAll {
    # Convert-Path required for PS7 or Join-Path fails
    $projectPath = "$($PSScriptRoot)/../.." | Convert-Path

    <#
        If the QA tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }

    $script:moduleName = $ProjectName

    $sourcePath = (
        Get-ChildItem -Path $projectPath\*\*.psd1 |
            Where-Object -FilterScript {
                ($_.Directory.Name -match 'source|src' -or $_.Directory.Name -eq $_.BaseName) `
                    -and $(
                    try
                    {
                        Test-ModuleManifest -Path $_.FullName -ErrorAction Stop
                    }
                    catch
                    {
                        $false
                    }
                )
            }
    ).Directory.FullName

    # A known gap may stay; once it is closed, a warning says to take it off the list.
    function Assert-Gap
    {
        param ([string]$Gap, [string[]]$Gaps, [string]$Name, [scriptblock]$Test)

        if ($Gap -notin $Gaps)
        {
            & $Test
            return
        }

        $closed = $true
        try { & $Test } catch { $closed = $false }
        if ($closed)
        {
            Write-Warning "$Name has no gap '$Gap' any more: take it off tests/QA/known-gaps.psd1"
        }
    }
}

Describe 'Changelog Management' -Tag 'Changelog' {

    It 'Changelog format compliant with keepachangelog format' -Skip:(![bool](Get-Command git -EA SilentlyContinue)) {
        { Get-ChangelogData -Path (Join-Path $ProjectPath 'CHANGELOG.md') -ErrorAction Stop } | Should -Not -Throw
    }

    It 'Changelog should have an Unreleased header' -Skip:$skipTest {
            (Get-ChangelogData -Path (Join-Path -Path $ProjectPath -ChildPath 'CHANGELOG.md') -ErrorAction Stop).Unreleased | Should -Not -BeNullOrEmpty
    }
}

Describe 'General module control' -Tags 'FunctionalQuality' {
    BeforeAll {
        # In a PowerShell of its own: unloading the module here takes it from the tests that follow.
        function Invoke-InNewShell
        {
            param ([string]$Command)

            $manifest = (Get-Module -Name $script:moduleName -ListAvailable | Select-Object -First 1).Path
            $output = pwsh -NoProfile -NonInteractive -Command "
                `$ErrorActionPreference = 'Stop'
                `$null = Import-Module -Name '$manifest' -Force
                $Command"
            return @{ ExitCode = $LASTEXITCODE; Output = $output | Select-Object -Last 1 }
        }
    }

    It 'Should import without errors' {
        $result = Invoke-InNewShell -Command "(Get-Module -Name $script:moduleName).Name"

        $result.ExitCode | Should -Be 0
        $result.Output | Should -Be $script:moduleName
    }

    It 'Should remove without error and import again' {
        $result = Invoke-InNewShell -Command @"
            Remove-Module -Name $script:moduleName
            if (Get-Module -Name $script:moduleName) { throw 'still loaded' }
            `$null = Import-Module -Name '$((Get-Module -Name $script:moduleName -ListAvailable | Select-Object -First 1).Path)'
            (Get-Module -Name $script:moduleName).Name
"@

        $result.ExitCode | Should -Be 0
        $result.Output | Should -Be $script:moduleName
    }
}

BeforeDiscovery {
    # Must use the imported module to build test cases.
    $allModuleFunctions = & $mut { Get-Command -Module $args[0] -CommandType Function } $script:moduleName

    # The gaps there were when publishing began to need green tests (known-gaps.psd1).
    $knownGaps = Import-PowerShellDataFile -Path "$PSScriptRoot/known-gaps.psd1"

    # Build test cases.
    $testCases = @()

    foreach ($function in $allModuleFunctions)
    {
        $testCases += @{
            Name = $function.Name
            Gaps = @($knownGaps.Keys.Where({ $knownGaps[$_] -is [array] -and $knownGaps[$_] -contains $function.Name }))
            KnownRules = @($knownGaps.ScriptAnalyzer.Keys.Where({ $knownGaps.ScriptAnalyzer[$_] -contains $function.Name }) | Sort-Object)
        }
    }
}

Describe 'Quality for module' -Tags 'TestQuality' {
    BeforeDiscovery {
        if (Get-Command -Name Invoke-ScriptAnalyzer -ErrorAction SilentlyContinue)
        {
            $scriptAnalyzerRules = Get-ScriptAnalyzerRule
        }
        else
        {
            if ($ErrorActionPreference -ne 'Stop')
            {
                Write-Warning -Message 'ScriptAnalyzer not found!'
            }
            else
            {
                throw 'ScriptAnalyzer not found!'
            }
        }
    }

    It 'Should have a unit test for <Name>' -ForEach $testCases {
        Assert-Gap -Gap 'UnitTest' -Gaps $Gaps -Name $Name -Test {
            Get-ChildItem -Path "$projectPath/tests" -Recurse -Include "$Name.Tests.ps1" | Should -Not -BeNullOrEmpty
        }
    }

    It 'Should pass Script Analyzer for <Name>' -ForEach $testCases -Skip:(-not $scriptAnalyzerRules) {
        $functionFile = Get-ChildItem -Path $sourcePath -Recurse -Include "$Name.ps1"
        Assert-Gap -Gap 'FileName' -Gaps $Gaps -Name $Name -Test {
            $functionFile | Should -Not -BeNullOrEmpty -Because "$Name needs a file of its own name"
        }
        if (-not $functionFile)
        {
            return
        }

        $pssaResult = (Invoke-ScriptAnalyzer -Path $functionFile.FullName)
        $report = $pssaResult | Format-Table -AutoSize | Out-String -Width 110
        $rules = @($pssaResult.RuleName | Sort-Object -Unique)

        @($rules.Where({ $_ -notin $KnownRules })) | Should -BeNullOrEmpty -Because "some rule triggered.`r`n`r`n $report"
        foreach ($rule in $KnownRules.Where({ $_ -notin $rules }))
        {
            Write-Warning "$Name keeps $rule now: take it off tests/QA/known-gaps.psd1"
        }
    }
}

Describe 'Help for module' -Tags 'helpQuality' {
    It 'Should have .SYNOPSIS for <Name>' -ForEach $testCases {
        Assert-Gap -Gap 'Synopsis' -Gaps $Gaps -Name $Name -Test {
            $functionFile = Get-ChildItem -Path $sourcePath -Recurse -Include "$Name.ps1"

            $scriptFileRawContent = Get-Content -Raw -Path $functionFile.FullName

            $abstractSyntaxTree = [System.Management.Automation.Language.Parser]::ParseInput($scriptFileRawContent, [ref] $null, [ref] $null)

            $astSearchDelegate = { $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }

            $parsedFunction = $abstractSyntaxTree.FindAll( $astSearchDelegate, $true ) |
                Where-Object -FilterScript {
                    $_.Name -eq $Name
                }

            $functionHelp = $parsedFunction.GetHelpContent()

            $functionHelp.Synopsis | Should -Not -BeNullOrEmpty
        }
    }

    It 'Should have a .DESCRIPTION with length greater than 40 characters for <Name>' -ForEach $testCases {
        Assert-Gap -Gap 'Description' -Gaps $Gaps -Name $Name -Test {
            $functionFile = Get-ChildItem -Path $sourcePath -Recurse -Include "$Name.ps1"

            $scriptFileRawContent = Get-Content -Raw -Path $functionFile.FullName

            $abstractSyntaxTree = [System.Management.Automation.Language.Parser]::ParseInput($scriptFileRawContent, [ref] $null, [ref] $null)

            $astSearchDelegate = { $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }

            $parsedFunction = $abstractSyntaxTree.FindAll($astSearchDelegate, $true) |
                Where-Object -FilterScript {
                    $_.Name -eq $Name
                }

            $functionHelp = $parsedFunction.GetHelpContent()

            $functionHelp.Description.Length | Should -BeGreaterThan 40
        }
    }

    It 'Should have at least one (1) example for <Name>' -ForEach $testCases {
        Assert-Gap -Gap 'Example' -Gaps $Gaps -Name $Name -Test {
            $functionFile = Get-ChildItem -Path $sourcePath -Recurse -Include "$Name.ps1"

            $scriptFileRawContent = Get-Content -Raw -Path $functionFile.FullName

            $abstractSyntaxTree = [System.Management.Automation.Language.Parser]::ParseInput($scriptFileRawContent, [ref] $null, [ref] $null)

            $astSearchDelegate = { $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }

            $parsedFunction = $abstractSyntaxTree.FindAll( $astSearchDelegate, $true ) |
                Where-Object -FilterScript {
                    $_.Name -eq $Name
                }

            $functionHelp = $parsedFunction.GetHelpContent()

            $functionHelp.Examples.Count | Should -BeGreaterThan 0
            $functionHelp.Examples[0] | Should -Match ([regex]::Escape($function.Name))
            $functionHelp.Examples[0].Length | Should -BeGreaterThan ($function.Name.Length + 10)

        }
    }

    It 'Should have described all parameters for <Name>' -ForEach $testCases {
        Assert-Gap -Gap 'Parameters' -Gaps $Gaps -Name $Name -Test {
            $functionFile = Get-ChildItem -Path $sourcePath -Recurse -Include "$Name.ps1"

            $scriptFileRawContent = Get-Content -Raw -Path $functionFile.FullName

            $abstractSyntaxTree = [System.Management.Automation.Language.Parser]::ParseInput($scriptFileRawContent, [ref] $null, [ref] $null)

            $astSearchDelegate = { $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }

            $parsedFunction = $abstractSyntaxTree.FindAll( $astSearchDelegate, $true ) |
                Where-Object -FilterScript {
                    $_.Name -eq $Name
                }

            $functionHelp = $parsedFunction.GetHelpContent()

            $parameters = $parsedFunction.Body.ParamBlock.Parameters.Name.VariablePath.ForEach({ $_.ToString() })

            foreach ($parameter in $parameters)
            {
                $functionHelp.Parameters.($parameter.ToUpper()) | Should -Not -BeNullOrEmpty -Because ('the parameter {0} must have a description' -f $parameter)
                $functionHelp.Parameters.($parameter.ToUpper()).Length | Should -BeGreaterThan 25 -Because ('the parameter {0} must have descriptive description' -f $parameter)
            }
        }
    }
}
