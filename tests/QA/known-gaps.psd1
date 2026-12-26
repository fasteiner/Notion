<#
    What the QA tests found missing when publishing began to need green tests (2026-12-26).
    The list only gets shorter: a new function or a new gap fails the tests. An entry
    whose gap is closed gives a warning: remove it then.
#>
@{
    # Examples that do not run yet, see examples.tests.ps1: the command (or page) and the number of the example.
    BrokenExample = @()
    ScriptAnalyzer = @{
        PSAvoidGlobalVars = @(
            'Add-NotionLogToFile'
        )
        PSUseSingularNouns = @(
            'Get-NotionBlockChildren'
            'Get-NotionPageChildren'
            'Test-NotionApiSettings'
        )
    }
}
