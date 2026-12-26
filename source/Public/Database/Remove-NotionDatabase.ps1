function Remove-NotionDatabase
{
    <#
    .SYNOPSIS
        Moves a Notion database to the trash.

    .DESCRIPTION
        The Remove-NotionDatabase function moves a database to the trash. Restore-NotionDatabase brings it back.
        For Notion, archiving a database and moving it to the trash is the same.

    .PARAMETER DatabaseId
        The ID of the database to remove. Databases can be piped in.

    .INPUTS
        [notion_database], [string]

    .OUTPUTS
        [notion_database]
        The database in the trash. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Remove-NotionDatabase -DatabaseId "12345678-90ab-cdef-1234-567890abcdef"

        Moves the database to the trash after a confirmation.

    .EXAMPLE
        Get-NotionDatabase -DatabaseId "12345678-90ab-cdef-1234-567890abcdef" | Remove-NotionDatabase -Confirm:$false

        Moves the piped database to the trash without asking.

    .LINK
        https://developers.notion.com/reference/update-a-database
    #>
    [Alias('Move-NotionDatabaseToArchive')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType([notion_database])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the database to remove")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId
    )

    process
    {
        if (-not $PSCmdlet.ShouldProcess("Database $DatabaseId", "Move to trash"))
        {
            return
        }
        $response = Invoke-NotionApiCall -method PATCH -uri "/databases/$DatabaseId" -body @{ in_trash = $true }
        if ($null -ne $response)
        {
            [notion_database]::ConvertFromObject($response) | Register-NotionReadRelation
        }
    }
}
