<#
    What the QA tests found missing when publishing began to need green tests (2026-12-26).
    The list only gets shorter: a new function or a new gap fails the tests. An entry
    whose gap is closed gives a warning: remove it then.
#>
@{
    UnitTest = @(
        'Get-NotionBlockChildren'
        'Get-NotionPageProperty'
        'New-NotionFile'
        'New-NotionParent'
        'Remove-NullValuesFromObject'
    )
    Synopsis = @(
        'Get-NotionBlockChildren'
    )
    Description = @(
        'Get-NotionBlockChildren'
    )
    Example = @(
        'Get-NotionBlockChildren'
    )
    Parameters = @(
        'Copy-NotionVariable'
        'Get-NotionBlockChildren'
        'New-NotionFile'
    )
    OutputType = @(
        'Add-NotionHeaderToBlock'
        'Connect-Notion'
        'ConvertTo-NotionObject'
        'Disconnect-Notion'
        'Get-NotionUser'
        'Invoke-NotionApiCall'
        'New-NotionBlock'
        'New-NotionBulletedListItemBlock'
        'New-NotionChildDatabaseBlock'
        'New-NotionColumnBlock'
        'New-NotionColumnListBlock'
        'New-NotionDividerBlock'
        'New-NotionEmbedBlock'
        'New-NotionEmoji'
        'New-NotionEquationBlock'
        'New-NotionFileBlock'
        'New-NotionLinkPreviewBlock'
        'New-NotionNumberedListItemBlock'
        'New-NotionParagraphBlock'
        'New-NotionQuoteBlock'
        'New-NotionRichTextAnnotation'
        'New-NotionSyncedBlock'
        'New-NotionTableOfContentsBlock'
        'New-NotionToDoBlock'
        'New-NotionToggleBlock'
        'Restore-NotionPage'
    )
    WhatIf = @(
        'Add-NotionBlockToPage'
        'Add-NotionDatabaseProperty'
        'Add-NotionDatabaseToParent'
        'Add-NotionHeaderToBlock'
        'Add-NotionPageToDatabase'
        'Edit-NotionDatabase'
        'New-NotionDatabase'
        'New-NotionPage'
        'Remove-NotionDatabaseProperty'
        'Restore-NotionDatabase'
    )
    ParameterName = @(
        'Add-NotionBlockToPage'
        'Add-NotionDatabaseProperty'
        'Add-NotionDatabaseToParent'
        'Add-NotionHeaderToBlock'
        'Add-NotionPageToDatabase'
        'Connect-Notion'
        'Edit-NotionDatabase'
        'Get-NotionBlock'
        'Invoke-NotionApiCall'
        'New-NotionBlock'
        'New-NotionDatabase'
        'New-NotionHeadingBlock'
        'New-NotionPage'
        'New-NotionPdfBlock'
        'New-NotionTableBlock'
        'New-NotionToDoBlock'
        'New-NotionVideoBlock'
        'Update-NotionPageProperty'
    )
    WriteHost = @(
        'Connect-Notion'
        'Disconnect-Notion'
        'New-NotionBlock'
        'New-NotionPage'
    )
    # Examples that do not run yet, see examples.tests.ps1: the command (or page) and the number of the example.
    BrokenExample = @(
        'Connect-Notion #1'
        'Get-NotionBlock #2'
        'Get-NotionPageProperty #1'
        'Get-NotionPageProperty #2'
        'Get-NotionUser #1'
        'New-NotionFile #4'
        'New-NotionParent #1'
    )
    ScriptAnalyzer = @{
        PSAvoidGlobalVars = @(
            'Add-NotionLogToFile'
        )
        PSAvoidTrailingWhitespace = @(
            'ConvertTo-NotionFormattedDateTime'
            'ConvertTo-NotionObject'
            'Disconnect-Notion'
            'Get-NotionBlock'
            'Get-NotionBlockChildren'
            'Get-NotionPageProperty'
            'Get-NotionUser'
            'New-NotionEmoji'
            'New-NotionFile'
            'Remove-NullValuesFromObject'
        )
        PSAvoidUsingWriteHost = @(
            'Remove-NullValuesFromObject'
        )
        PSUseBOMForUnicodeEncodedFile = @(
            'New-NotionEmoji'
        )
        PSUseOutputTypeCorrectly = @(
            'New-NotionEmoji'
        )
        PSUseSingularNouns = @(
            'Get-NotionBlockChildren'
            'Get-NotionPageChildren'
            'Test-NotionApiSettings'
        )
    }
}
