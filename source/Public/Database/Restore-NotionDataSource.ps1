function Restore-NotionDataSource
{
    <#
    .SYNOPSIS
        Brings a Notion data source back from the trash.

    .DESCRIPTION
        Takes a data source with its pages out of the trash.

    .PARAMETER DataSourceId
        The ID of the data source. It is not the ID of the database. Data sources can be piped in.

    .INPUTS
        [notion_data_source], [string]

    .OUTPUTS
        [notion_data_source]
        The data source. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Restore-NotionDataSource -DataSourceId "12345678-90ab-cdef-1234-567890abcdef" -WhatIf

        Shows what would happen and changes nothing.

    .EXAMPLE
        Get-NotionDataSource -DatabaseId $databaseId | Where-Object -Property in_trash | Restore-NotionDataSource

        Brings back all data sources of a database that are in the trash.

    .LINK
        https://developers.notion.com/reference/update-a-data-source
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_data_source])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the data source")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DataSourceId
    )

    process
    {
        if (-not $PSCmdlet.ShouldProcess("Data source $DataSourceId", "Restore from trash"))
        {
            return
        }
        $response = Invoke-NotionApiCall -Uri "/data_sources/$DataSourceId" -Method PATCH -Body @{ in_trash = $false } -APIVersion $script:NotionDataSourceVersion
        if ($null -ne $response)
        {
            [notion_data_source]::ConvertFromObject($response) | Register-NotionReadRelation
        }
    }
}
