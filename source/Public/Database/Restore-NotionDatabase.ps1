function Restore-NotionDatabase
{
    <#
    .SYNOPSIS
        Brings a Notion database back from the trash.

    .DESCRIPTION
        The Restore-NotionDatabase function takes a database out of the trash.

    .PARAMETER DatabaseId
        The ID of the database to restore. Databases can be piped in.

    .INPUTS
        [notion_database], [string]

    .OUTPUTS
        [notion_database]
        The restored database. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Restore-NotionDatabase -DatabaseId "12345678-90ab-cdef-1234-567890abcdef"

        Brings the database back.

    .EXAMPLE
        $database = Remove-NotionDatabase -DatabaseId "12345678-90ab-cdef-1234-567890abcdef"
        $database | Restore-NotionDatabase

        Brings a database back that was just removed.

    .LINK
        https://developers.notion.com/reference/update-a-database
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_database])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the database to restore")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId
    )

    process
    {
        if (-not $PSCmdlet.ShouldProcess("Database $DatabaseId", "Restore from trash"))
        {
            return
        }
        $response = Invoke-NotionApiCall -method PATCH -uri "/databases/$DatabaseId" -body @{ in_trash = $false }
        if ($null -ne $response)
        {
            [notion_database]::ConvertFromObject($response) | Register-NotionReadRelation
        }
    }
}
