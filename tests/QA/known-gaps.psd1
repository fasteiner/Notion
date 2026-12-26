<#
    What the QA tests found missing when publishing began to need green tests (2026-12-26).
    The list only gets shorter: a new function or a new gap fails the tests. An entry
    whose gap is closed gives a warning: remove it then.
#>
@{
    UnitTest = @(
        'Add-NotionDatabaseProperty'
        'Add-NotionDatabaseToParent'
        'Add-NotionLogToFile'
        'Add-NotionPageToDatabase'
        'Disconnect-Notion'
        'Edit-NotionDatabase'
        'Get-NotionBlockChildren'
        'Get-NotionDatabase'
        'Get-NotionPage'
        'Get-NotionPageChildren'
        'Get-NotionPageProperty'
        'Invoke-NotionApiCall'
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
        'Test-NotionApiSettings'
        'Update-NotionPageProperty'
    )
    Synopsis = @(
        'Get-NotionBlockChildren'
        'New-NotionDatabasePropertyObject'
    )
    Description = @(
        'Add-NotionLogToFile'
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
        'Invoke-NotionApiCall'
        'New-NotionDatabasePropertyObject'
        'New-NotionFile'
        'New-NotionPage'
    )
    FileName = @(
        'New-NotionDatabasePropertyObject'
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
        'Invoke-NotionApiCall #1'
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
            'Connect-Notion'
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
            'Invoke-NotionApiCall'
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
            'Add-NotionLogToFile'
            'Connect-Notion'
            'Disconnect-Notion'
            'New-NotionPage'
            'Remove-NullValuesFromObject'
        )
        PSPossibleIncorrectComparisonWithNull = @(
            'Connect-Notion'
        )
        PSShouldProcess = @(
            'Remove-NotionDatabaseProperty'
        )
        PSUseBOMForUnicodeEncodedFile = @(
            'ConvertTo-NotionObject'
            'New-NotionEmoji'
            'New-NotionPage'
        )
        PSUseOutputTypeCorrectly = @(
            'New-NotionEmoji'
            'Restore-NotionPage'
        )
        PSUseShouldProcessForStateChangingFunctions = @(
            'New-NotionBookmarkBlock'
            'New-NotionBreadcrumbBlock'
            'New-NotionBulletedListItemBlock'
            'New-NotionCalloutBlock'
            'New-NotionCodeBlock'
            'New-NotionColumnBlock'
            'New-NotionColumnListBlock'
            'New-NotionDatabase'
            'New-NotionDividerBlock'
            'New-NotionEmbedBlock'
            'New-NotionEmoji'
            'New-NotionEquationBlock'
            'New-NotionFile'
            'New-NotionFileBlock'
            'New-NotionHeadingBlock'
            'New-NotionImageBlock'
            'New-NotionNumberedListItemBlock'
            'New-NotionPage'
            'New-NotionParagraphBlock'
            'New-NotionParent'
            'New-NotionPdfBlock'
            'New-NotionQuoteBlock'
            'New-NotionRichText'
            'New-NotionRichTextAnnotation'
            'New-NotionRichTextEquation'
            'New-NotionRichTextText'
            'New-NotionSyncedBlock'
            'New-NotionTableBlock'
            'New-NotionTableOfContentsBlock'
            'New-NotionTableRowBlock'
            'New-NotionToDoBlock'
            'New-NotionToggleBlock'
            'New-NotionVideoBlock'
            'Remove-DefaultPropertyNames'
            'Remove-NullValuesFromObject'
        )
        PSUseSingularNouns = @(
            'Get-NotionBlockChildren'
            'Get-NotionPageChildren'
            'Remove-DefaultPropertyNames'
            'Test-NotionApiSettings'
        )
    }
}
