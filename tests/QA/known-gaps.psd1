<#
    What the QA tests found missing when publishing began to need green tests (2026-12-26).
    The list only gets shorter: a new function or a new gap fails the tests. An entry
    whose gap is closed gives a warning: remove it then.
#>
@{
    UnitTest = @(
        'Add-NotionDatabaseProperty'
        'Add-NotionDatabaseToParent'
        'Add-NotionPageToDatabase'
        'Edit-NotionDatabase'
        'Get-NotionBlockChildren'
        'Get-NotionDatabase'
        'Get-NotionPage'
        'Get-NotionPageChildren'
        'Get-NotionPageProperty'
        'Move-NotionDatabaseToArchive'
        'Move-NotionPageToArchive'
        'New-NotionDatabasePropertyObject'
        'New-NotionFile'
        'New-NotionPage'
        'New-NotionParent'
        'Remove-DefaultPropertyNames'
        'Remove-NotionDatabase'
        'Remove-NotionDatabaseProperty'
        'Remove-NotionPage'
        'Remove-NullValuesFromObject'
        'Restore-NotionDatabase'
        'Restore-NotionPage'
        'Update-NotionPageProperty'
    )
    Synopsis = @(
        'Get-NotionBlockChildren'
        'New-NotionDatabasePropertyObject'
    )
    Description = @(
        'Get-NotionBlockChildren'
        'New-NotionDatabasePropertyObject'
    )
    Example = @(
        'Get-NotionBlockChildren'
        'New-NotionDatabasePropertyObject'
    )
    Parameters = @(
        'Copy-NotionVariable'
        'Get-NotionBlockChildren'
        'New-NotionDatabasePropertyObject'
        'New-NotionFile'
        'New-NotionPage'
    )
    FileName = @(
        'New-NotionDatabasePropertyObject'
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
        'Add-NotionDatabaseProperty #1'
        'Add-NotionDatabaseProperty #2'
        'Add-NotionDatabaseProperty #3'
        'Add-NotionPageToDatabase #1'
        'Connect-Notion #1'
        'Get-NotionBlock #2'
        'Get-NotionPageChildren #3'
        'Get-NotionPageProperty #1'
        'Get-NotionPageProperty #2'
        'Get-NotionUser #1'
        'Move-NotionDatabaseToArchive #1'
        'Move-NotionPageToArchive #1'
        'New-NotionFile #4'
        'New-NotionPage #1'
        'New-NotionParent #1'
        'Remove-NotionDatabaseProperty #1'
        'Remove-NotionDatabaseProperty #2'
        'Remove-NotionDatabaseProperty #3'
        'Remove-NotionDatabaseProperty #4'
        'Remove-NotionPage #1'
    )
    ScriptAnalyzer = @{
        PSAvoidGlobalVars = @(
            'Add-NotionLogToFile'
        )
        PSAvoidTrailingWhitespace = @(
            'Add-NotionDatabaseProperty'
            'Add-NotionDatabaseToParent'
            'Add-NotionPageToDatabase'
            'ConvertTo-NotionFormattedDateTime'
            'ConvertTo-NotionObject'
            'Disconnect-Notion'
            'Edit-NotionDatabase'
            'Get-NotionBlock'
            'Get-NotionBlockChildren'
            'Get-NotionDatabase'
            'Get-NotionPage'
            'Get-NotionPageChildren'
            'Get-NotionPageProperty'
            'Get-NotionUser'
            'Move-NotionDatabaseToArchive'
            'Move-NotionPageToArchive'
            'New-NotionDatabase'
            'New-NotionEmoji'
            'New-NotionFile'
            'New-NotionPage'
            'Remove-DefaultPropertyNames'
            'Remove-NotionDatabase'
            'Remove-NotionDatabaseProperty'
            'Remove-NotionPage'
            'Remove-NullValuesFromObject'
            'Restore-NotionDatabase'
            'Restore-NotionPage'
            'Update-NotionPageProperty'
        )
        PSAvoidUsingWriteHost = @(
            'New-NotionPage'
            'Remove-NullValuesFromObject'
        )
        PSShouldProcess = @(
            'Remove-NotionDatabaseProperty'
        )
        PSUseBOMForUnicodeEncodedFile = @(
            'New-NotionEmoji'
            'New-NotionPage'
        )
        PSUseOutputTypeCorrectly = @(
            'New-NotionEmoji'
            'Restore-NotionPage'
        )
        PSUseSingularNouns = @(
            'Get-NotionBlockChildren'
            'Get-NotionPageChildren'
            'Remove-DefaultPropertyNames'
            'Test-NotionApiSettings'
        )
    }
}
