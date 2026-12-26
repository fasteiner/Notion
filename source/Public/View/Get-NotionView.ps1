function Get-NotionView
{
    <#
    .SYNOPSIS
        Gets one view, or the views of a database.

    .DESCRIPTION
        A view defines how the entries of a database are filtered, sorted and shown. The function returns one view
        by its id, or all views of a database or a data source.

        Notion lists views only by their id. Each view is read with a request of its own, so a list of ten views
        takes eleven requests. Use -First to get fewer.

    .PARAMETER ViewId
        The id of the view. Ids can be piped in.

    .PARAMETER View
        A view that is read again, for example to see a change. Views can be piped in.

    .PARAMETER Database
        The database whose views are returned, for example from Get-NotionDatabase. Databases can be piped in.

    .PARAMETER DatabaseId
        The id of the database whose views are returned.

    .PARAMETER DataSource
        The data source whose views are returned, for example from Get-NotionDataSource. Data sources can be piped in.

    .PARAMETER DataSourceId
        The id of the data source whose views are returned. This includes linked views on other pages, as far as the
        integration has access to them.

    .PARAMETER First
        Returns only this many views.

    .INPUTS
        [string], [notion_view], [notion_database], [notion_data_source]

    .OUTPUTS
        [notion_view]

    .EXAMPLE
        Get-NotionView -DatabaseId $databaseId

        Gets all views of the database.

    .EXAMPLE
        Get-NotionDatabase -DatabaseId $databaseId | Get-NotionView | Where-Object type -eq "board"

        Gets the boards of the database.

    .EXAMPLE
        Get-NotionView -ViewId "a3f1b2c4-5678-4def-abcd-1234567890ab"

        Gets one view. Its id is the part after "v=" in the link of the view.

    .LINK
        https://developers.notion.com/reference/list-views

    .LINK
        https://developers.notion.com/reference/retrieve-a-view
    #>
    [CmdletBinding(DefaultParameterSetName = "ViewId")]
    [OutputType([notion_view])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = "ViewId", ValueFromPipeline = $true, HelpMessage = "The id of the view")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$ViewId,

        # Views, databases and data sources all have an id. The type tells them apart in the pipeline.
        [Parameter(Mandatory = $true, ParameterSetName = "View", ValueFromPipeline = $true, HelpMessage = "The view to read again")]
        [notion_view]$View,

        [Parameter(Mandatory = $true, ParameterSetName = "Database", ValueFromPipeline = $true, HelpMessage = "The database whose views are returned")]
        [notion_database]$Database,

        [Parameter(Mandatory = $true, ParameterSetName = "DatabaseId", HelpMessage = "The id of the database whose views are returned")]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId,

        [Parameter(Mandatory = $true, ParameterSetName = "DataSource", ValueFromPipeline = $true, HelpMessage = "The data source whose views are returned")]
        [notion_data_source]$DataSource,

        [Parameter(Mandatory = $true, ParameterSetName = "DataSourceId", HelpMessage = "The id of the data source whose views are returned")]
        [ValidateNotNullOrEmpty()]
        [string]$DataSourceId,

        [Parameter(ParameterSetName = "Database", HelpMessage = "The number of views to return")]
        [Parameter(ParameterSetName = "DatabaseId")]
        [Parameter(ParameterSetName = "DataSource")]
        [Parameter(ParameterSetName = "DataSourceId")]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$First
    )

    process
    {
        $version = @{ APIVersion = $script:NotionDataSourceVersion }
        $ids = $View ? $View.id : $ViewId
        $query = switch ($PSCmdlet.ParameterSetName)
        {
            "Database" { @{ database_id = $Database.id } }
            "DatabaseId" { @{ database_id = $DatabaseId } }
            "DataSource" { @{ data_source_id = $DataSource.id } }
            "DataSourceId" { @{ data_source_id = $DataSourceId } }
        }
        if ($query)
        {
            $limit = $First ? @{ First = $First } : @{}
            $ids = @(Invoke-NotionApiCall -Uri "/views" -Method GET -QueryParameter $query @version @limit).ForEach({ $_.id })
        }
        foreach ($id in $ids)
        {
            $response = Invoke-NotionApiCall -Uri "/views/$id" -Method GET @version
            if ($null -ne $response)
            {
                [notion_view]::ConvertFromObject($response)
            }
        }
    }
}
