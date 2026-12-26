function Remove-NotionDataSource
{
    <#
    .SYNOPSIS
        Moves a Notion data source to the trash.

    .DESCRIPTION
        Moves a data source with its pages to the trash. Restore-NotionDataSource brings it back. The database stays.

        Notion still counts a data source in the trash: a database that has another one keeps refusing the commands that
        need exactly one, such as Get-NotionDatabase.

    .PARAMETER DataSourceId
        The ID of the data source. It is not the ID of the database. Data sources can be piped in.

    .INPUTS
        [notion_data_source], [string]

    .OUTPUTS
        [notion_data_source]
        The data source. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Remove-NotionDataSource -DataSourceId "12345678-90ab-cdef-1234-567890abcdef" -WhatIf

        Shows what would happen and changes nothing.

    .EXAMPLE
        Get-NotionDataSource -DataSourceId "12345678-90ab-cdef-1234-567890abcdef" | Remove-NotionDataSource -Confirm:$false

        Moves the piped data source to the trash without asking.

    .LINK
        https://developers.notion.com/reference/update-a-data-source
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType([notion_data_source])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the data source")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DataSourceId
    )

    process
    {
        if (-not $PSCmdlet.ShouldProcess("Data source $DataSourceId", "Move to trash"))
        {
            return
        }
        $response = Invoke-NotionApiCall -Uri "/data_sources/$DataSourceId" -Method PATCH -Body @{ in_trash = $true } -APIVersion $script:NotionDataSourceVersion
        if ($null -ne $response)
        {
            [notion_data_source]::ConvertFromObject($response) | Register-NotionReadRelation
        }
    }
}
