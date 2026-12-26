function New-NotionView
{
    <#
    .SYNOPSIS
        Creates a view of a database.

    .DESCRIPTION
        Creates a view in a database, for example a table with a filter of its own or a board.

        A view belongs to one data source of the database. Most databases have only one, which is found by itself.
        If there are several, the function writes an error that names them; choose one with -DataSourceId.

        A chart and a map need a configuration, Notion refuses them without one. A dashboard has no filter, sorts or
        configuration of its own.

    .PARAMETER DatabaseId
        The id of the database. Ids and databases can be piped in.

    .PARAMETER DataSourceId
        The id of the data source the view shows. Only needed if the database has several.

    .PARAMETER Name
        The name of the view, shown on its tab.

    .PARAMETER Type
        The type of the view: table, board, list, calendar, timeline, gallery, form, chart, map or dashboard.
        A chart and a map need -Configuration.

    .PARAMETER Filter
        A filter created with New-NotionFilter, or a hashtable in the format of the Notion API.

    .PARAMETER Sort
        One or more sort orders, the first one takes precedence: created with New-NotionSort, the name of a property
        (ascending), or a hashtable in the format of the Notion API. A view cannot be sorted by a timestamp, only by
        a property of the type created_time or last_edited_time.

    .PARAMETER QuickFilter
        The filters shown above the view as a hashtable: the name of the property and a filter for it, created with
        New-NotionFilter or a condition in the format of the Notion API. @{} instead of a filter is one without a
        condition. The quick filters of a view that was read can be given as well.

    .PARAMETER Configuration
        The layout as a hashtable in the format of the Notion API, for example the columns of a table or the grouping
        of a board. It depends on the type of the view. The configuration of a view that was read can be given as well.

    .PARAMETER Position
        Start or End of the tabs of the database. The default is the end.

    .PARAMETER After
        The id of a view of the database. The new view is placed after it.

    .INPUTS
        [string], [notion_database]

    .OUTPUTS
        [notion_view]
        The new view. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        $open = New-NotionFilter -Property "Done" -Type checkbox -Operator equals -Value $false
        New-NotionView -DatabaseId $databaseId -Name "Open" -Type table -Filter $open -Sort "Due"

        Creates a table with the open entries, sorted by the property "Due".

    .EXAMPLE
        New-NotionView -DatabaseId $databaseId -Name "Overview" -Type table -Position Start -Configuration @{ wrap_cells = $true }

        Creates a table with wrapped cells as the first tab.

    .LINK
        https://developers.notion.com/reference/create-view

    .LINK
        https://developers.notion.com/guides/data-apis/working-with-views
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "Medium")]
    [OutputType([notion_view])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the database to create the view in")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId,

        [Parameter(HelpMessage = "The id of the data source the view shows")]
        [ValidateNotNullOrEmpty()]
        [string]$DataSourceId,

        [Parameter(Mandatory = $true, HelpMessage = "The name of the view")]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory = $true, HelpMessage = "The type of the view")]
        [ValidateSet("table", "board", "list", "calendar", "timeline", "gallery", "form", "chart", "map", "dashboard")]
        [string]$Type,

        [Parameter(HelpMessage = "The filter of the view")]
        [ValidateNotNull()]
        [object]$Filter,

        [Parameter(HelpMessage = "The sort orders of the view")]
        [ValidateNotNull()]
        [object[]]$Sort,

        [Parameter(HelpMessage = "The filters shown above the view")]
        [ValidateNotNull()]
        [object]$QuickFilter,

        [Parameter(HelpMessage = "The layout in the format of the Notion API")]
        [ValidateNotNull()]
        [object]$Configuration,

        [Parameter(HelpMessage = "Start or End of the tabs of the database")]
        [ValidateSet("Start", "End")]
        [string]$Position,

        [Parameter(HelpMessage = "The id of the view to place the new one after")]
        [ValidateNotNullOrEmpty()]
        [string]$After
    )

    process
    {
        $Type = $Type.ToLowerInvariant()
        try
        {
            if ($Position -and $After)
            {
                throw [System.ArgumentException]::new("Position and After cannot be used together.")
            }
            $body = ConvertTo-NotionViewRequest -Parameter $PSBoundParameters -Type $Type
        }
        catch
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The view '$Name' was not created. $($_.Exception.Message)", $_.Exception),
                    "InvalidView", [System.Management.Automation.ErrorCategory]::InvalidArgument, $Name))
            return
        }
        if (-not $PSCmdlet.ShouldProcess("Database $DatabaseId", "Create the $Type view '$Name'"))
        {
            return
        }

        $source = $DataSourceId ? $DataSourceId : (Resolve-NotionDataSource -DatabaseId $DatabaseId -Cmdlet $PSCmdlet)
        if (-not $source)
        {
            return # Resolve-NotionDataSource wrote the error
        }
        $body.database_id = $DatabaseId
        $body.data_source_id = $source
        $body.name = $Name
        $body.type = $Type
        if ($After)
        {
            $body.position = [ordered]@{ type = "after_view"; view_id = $After }
        }
        elseif ($Position)
        {
            $body.position = @{ type = $Position.ToLowerInvariant() }
        }
        $response = Invoke-NotionApiCall -Uri "/views" -Method POST -Body $body -APIVersion $script:NotionDataSourceVersion
        if ($null -ne $response)
        {
            [notion_view]::ConvertFromObject($response)
        }
    }
}
