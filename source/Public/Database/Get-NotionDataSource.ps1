function Get-NotionDataSource
{
    <#
    .SYNOPSIS
        Reads a data source, or all data sources of a database.

    .DESCRIPTION
        A database contains one or more data sources, and a data source has the columns and the pages. The command returns
        a data source with its title and its columns. A database with several data sources can only be read this way.

    .PARAMETER DataSourceId
        The id of the data source. It is not the id of the database. Ids and data sources can be piped in.

    .PARAMETER DatabaseId
        The id of a database: returns all of its data sources, with one request for the list and one for each of them.
        Those in the trash are returned too, with in_trash = $true.
        Databases can be piped in.

    .EXAMPLE
        Get-NotionDataSource -DatabaseId "668d797c-76fa-4934-9b05-ad288df2d136"

        Returns the data sources of the database.

    .EXAMPLE
        $source = Get-NotionDataSource -DataSourceId "bc1211ca-e3f1-4939-ae34-5260b16f627c"
        $source.properties.GetEnumerator() | ForEach-Object { "$($_.Key): $($_.Value.type)" }

        Lists the columns of a data source with their types.

    .EXAMPLE
        Get-NotionDatabase -DatabaseId "668d797c-76fa-4934-9b05-ad288df2d136" | Get-NotionDataSource | New-NotionPage -Title "New entry"

        Creates a page in the data source of the database.

    .OUTPUTS
        notion_data_source

    .LINK
        https://developers.notion.com/reference/retrieve-a-data-source
    #>
    [CmdletBinding(DefaultParameterSetName = 'DataSource')]
    [OutputType([notion_data_source])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = 'DataSource', ValueFromPipeline = $true, HelpMessage = "The id of the data source")]
        [ValidateNotNullOrEmpty()]
        [string]$DataSourceId,

        [Parameter(Mandatory = $true, ParameterSetName = 'Database', ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the database")]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId
    )

    process
    {
        # A data source from the pipeline has an id like a database
        $ids = if ($MyInvocation.ExpectingInput -and $_ -is [notion_data_source])
        {
            $_.id
        }
        elseif ($DatabaseId)
        {
            Resolve-NotionDataSource -DatabaseId $DatabaseId -Cmdlet $PSCmdlet -All
        }
        else
        {
            $DataSourceId
        }
        foreach ($id in $ids)
        {
            $response = Invoke-NotionApiCall -Uri "/data_sources/$id" -Method GET -APIVersion $script:NotionDataSourceVersion
            if ($null -ne $response)
            {
                [notion_data_source]::ConvertFromObject($response) | Register-NotionReadRelation
            }
        }
    }
}
