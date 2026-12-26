<#
    What the QA tests found missing when publishing began to need green tests (2026-12-26).
    The list only gets shorter: a new function or a new gap fails the tests, and so does an entry
    whose gap is closed. Remove the entry then.
#>
@{
    UnitTest = @(
        'Add-NotionBlockToPage'
        'Add-NotionDatabaseProperty'
        'Add-NotionHeaderToBlock'
        'Add-NotionLogToFile'
        'Disconnect-Notion'
        'Get-NotionBlock'
        'Get-NotionBlockChildren'
        'Get-NotionPageProperty'
        'Invoke-NotionApiCall'
        'New-NotionDatabasePropertyObject'
        'New-NotionFile'
        'New-NotionParent'
        'Remove-NotionBlock'
        'Remove-NullValuesFromObject'
        'Test-NotionApiSettings'
        'Update-NotionBlock'
    )
    Synopsis = @(
        'Get-NotionBlockChildren'
        'New-NotionBlock'
        'New-NotionDatabasePropertyObject'
        'New-NotionImageBlock'
        'New-NotionLinkPreviewBlock'
    )
    Description = @(
        'Add-NotionLogToFile'
        'Get-NotionBlockChildren'
        'New-NotionBlock'
        'New-NotionDatabasePropertyObject'
        'New-NotionImageBlock'
        'New-NotionLinkPreviewBlock'
    )
    Example = @(
        'Get-NotionBlockChildren'
        'New-NotionBlock'
        'New-NotionDatabasePropertyObject'
        'New-NotionImageBlock'
        'New-NotionLinkPreviewBlock'
        'New-NotionRichTextEquation'
    )
    Parameters = @(
        'Copy-NotionVariable'
        'Get-NotionBlockChildren'
        'Invoke-NotionApiCall'
        'New-NotionBlock'
        'New-NotionDatabasePropertyObject'
        'New-NotionFile'
        'New-NotionFileBlock'
        'New-NotionImageBlock'
        'New-NotionRichText'
        'New-NotionTableBlock'
        'New-NotionToDoBlock'
    )
    FileName = @(
        'New-NotionDatabasePropertyObject'
    )
    ScriptAnalyzer = @{
        PSAvoidGlobalVars = @(
            'Add-NotionLogToFile'
        )
        PSAvoidTrailingWhitespace = @(
            'Add-NotionBlockToPage'
            'Add-NotionDatabaseProperty'
            'Add-NotionHeaderToBlock'
            'Connect-Notion'
            'ConvertTo-NotionFormattedDateTime'
            'ConvertTo-NotionObject'
            'Disconnect-Notion'
            'Get-NotionBlock'
            'Get-NotionBlockChildren'
            'Get-NotionPageProperty'
            'Get-NotionUser'
            'Invoke-NotionApiCall'
            'New-NotionBlock'
            'New-NotionBookmarkBlock'
            'New-NotionBreadcrumbBlock'
            'New-NotionCalloutBlock'
            'New-NotionCodeBlock'
            'New-NotionEmoji'
            'New-NotionFile'
            'New-NotionHeadingBlock'
            'New-NotionParagraphBlock'
            'New-NotionPdfBlock'
            'New-NotionRichTextAnnotation'
            'New-NotionRichTextEquation'
            'New-NotionTableBlock'
            'New-NotionVideoBlock'
            'Remove-NotionBlock'
            'Remove-NullValuesFromObject'
            'Update-NotionBlock'
        )
        PSAvoidUsingWriteHost = @(
            'Add-NotionLogToFile'
            'Connect-Notion'
            'Disconnect-Notion'
            'New-NotionBlock'
            'Remove-NullValuesFromObject'
        )
        PSPossibleIncorrectComparisonWithNull = @(
            'Connect-Notion'
        )
        PSUseBOMForUnicodeEncodedFile = @(
            'ConvertTo-NotionObject'
            'New-NotionEmoji'
        )
        PSUseOutputTypeCorrectly = @(
            'New-NotionBookmarkBlock'
            'New-NotionBulletedListItemBlock'
            'New-NotionChildDatabaseBlock'
            'New-NotionColumnBlock'
            'New-NotionColumnListBlock'
            'New-NotionDividerBlock'
            'New-NotionEmbedBlock'
            'New-NotionEmoji'
            'New-NotionEquationBlock'
            'New-NotionFileBlock'
            'New-NotionNumberedListItemBlock'
            'New-NotionParagraphBlock'
            'New-NotionQuoteBlock'
            'New-NotionRichText'
            'New-NotionRichTextAnnotation'
            'New-NotionRichTextEquation'
            'New-NotionRichTextText'
            'New-NotionSyncedBlock'
            'New-NotionTableOfContentsBlock'
            'New-NotionToDoBlock'
            'New-NotionToggleBlock'
        )
        PSUseShouldProcessForStateChangingFunctions = @(
            'New-NotionBlock'
            'New-NotionBookmarkBlock'
            'New-NotionBreadcrumbBlock'
            'New-NotionBulletedListItemBlock'
            'New-NotionCalloutBlock'
            'New-NotionChildDatabaseBlock'
            'New-NotionChildPageBlock'
            'New-NotionCodeBlock'
            'New-NotionColumnBlock'
            'New-NotionColumnListBlock'
            'New-NotionDividerBlock'
            'New-NotionEmbedBlock'
            'New-NotionEmoji'
            'New-NotionEquationBlock'
            'New-NotionFile'
            'New-NotionFileBlock'
            'New-NotionHeadingBlock'
            'New-NotionImageBlock'
            'New-NotionLinkPreviewBlock'
            'New-NotionNumberedListItemBlock'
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
            'Remove-NullValuesFromObject'
        )
        PSUseSingularNouns = @(
            'Get-NotionBlockChildren'
            'Get-NotionPageChildren'
            'Test-NotionApiSettings'
        )
    }
}
