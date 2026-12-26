<#
    Scripts written for 0.14.1, the last version before 1.0, call these commands and aliases. Each of them has to
    exist, or the table "Removed commands" in docs/migration-1.0.md says what to use instead.
#>
BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)\..\.." | Convert-Path

    <#
        If the QA tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }

    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Get-Module -Name $global:moduleName -ListAvailable |
        Select-Object -First 1 |
            Import-Module -Force -ErrorAction Stop -PassThru

    $names = @(
        'Add-NotionBlockToPage'
        'Add-NotionDatabaseProperty'
        'Add-NotionDatabaseToParent'
        'Add-NotionHeaderToBlock'
        'Add-NotionHeaderToPage'
        'Add-NotionHeadingToBlock'
        'Add-NotionHeadingToPage'
        'Add-NotionPageToDatabase'
        'Connect-Notion'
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
        'New-NotionDatabase'
        'New-NotionDividerBlock'
        'New-NotionEmbedBlock'
        'New-NotionEmoji'
        'New-NotionEquationBlock'
        'New-NotionFile'
        'New-NotionFileBlock'
        'New-NotionHeading'
        'New-NotionHeadingBlock'
        'New-NotionImageBlock'
        'New-NotionLinkPreviewBlock'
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
        'New-NotionTextBlock'
        'New-NotionToDoBlock'
        'New-NotionToggleBlock'
        'New-NotionVideoBlock'
        'Remove-NotionBlock'
        'Remove-NotionDatabase'
        'Remove-NotionDatabaseProperty'
        'Remove-NotionPage'
        'Restore-NotionDatabase'
        'Restore-NotionPage'
        'Update-NotionBlock'
        'Update-NotionPageProperty'
    )
    $testCases = $names.ForEach({ @{ Name = $_ } })
}

Describe 'Names of version 0.14.1' -Tag 'FunctionalQuality' {
    BeforeAll {
        $guide = Get-Content -Path "$PSScriptRoot/../../docs/migration-1.0.md" -Raw
        $removed = [regex]::Match($guide, '(?s)## Removed commands(.*?)\n## ').Groups[1].Value
        $commands = (Get-Command -Module $global:moduleName).Name
    }

    It 'Should still have <Name>, or name it as removed' -ForEach $testCases {
        # In the first column of the table
        $isRemoved = $removed -match "(?m)^\| [^|]*``$Name``[^|]*\|"
        ($Name -in $commands) -bxor $isRemoved | Should -BeTrue -Because "a script that calls $Name needs the command or advice in docs/migration-1.0.md, and not both"
    }
}
