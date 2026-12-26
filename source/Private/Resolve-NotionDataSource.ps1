function Resolve-NotionDataSource
{
    <#
    .SYNOPSIS
        Finds the data source of a database.

    .DESCRIPTION
        Asks for the database with the API version of data sources and returns the id of its data source. If there are
        several that are not in the trash, the module does not pick one: it writes an error that names them, and returns nothing. All errors are
        written in the name of the calling command, which only has to stop when nothing comes back.

    .PARAMETER DatabaseId
        The id of the database whose data source is needed.

    .PARAMETER Cmdlet
        The $PSCmdlet of the calling command. It should have a parameter -DataSourceId, the error points to it.

    .PARAMETER Parameter
        Where the caller can give the id of a data source, for the error. The default is its own -DataSourceId.

    .PARAMETER All
        Returns the ids of all data sources of the database, also of those in the trash.

    .EXAMPLE
        $dataSourceId = Resolve-NotionDataSource -DatabaseId $DatabaseId -Cmdlet $PSCmdlet

        Returns the id if the database has exactly one data source.

    .OUTPUTS
        The id as text, with -All one for each data source.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The id of the database")]
        [string]$DatabaseId,

        [Parameter(Mandatory = $true, HelpMessage = "The PSCmdlet of the calling command")]
        [System.Management.Automation.PSCmdlet]$Cmdlet,

        [Parameter(HelpMessage = "Where the id of a data source can be given")]
        [string]$Parameter = '-DataSourceId',

        [Parameter(HelpMessage = "Return the ids of all data sources")]
        [switch]$All
    )

    $response = Invoke-NotionApiCall -Uri "/databases/$DatabaseId" -Method GET -APIVersion $script:NotionDataSourceVersion
    if ($null -eq $response)
    {
        return
    }
    $sources = @($response.data_sources | Where-Object { $_.id })
    if ($sources.Count -eq 0)
    {
        $Cmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                [System.InvalidOperationException]::new("The database $DatabaseId has no data source that this integration can read. Share the original database with the integration, not a linked view of it."),
                'NoDataSource', [System.Management.Automation.ErrorCategory]::ObjectNotFound, $DatabaseId))
        return
    }
    if (-not $All -and $sources.Count -gt 1)
    {
        # The list also has the data sources in the trash, without saying which they are.
        $active = [System.Collections.Generic.List[object]]::new()
        foreach ($source in $sources)
        {
            $answer = Invoke-NotionApiCall -Uri "/data_sources/$($source.id)" -Method GET -APIVersion $script:NotionDataSourceVersion
            if ($null -eq $answer)
            {
                # The error is written. Without this answer it is not clear which one is meant.
                return
            }
            if (-not $answer.in_trash)
            {
                $active.Add($source)
            }
        }
        $sources = $active.ToArray()
        if ($sources.Count -eq 0)
        {
            $Cmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.InvalidOperationException]::new("All data sources of the database $DatabaseId are in the trash. Restore-NotionDataSource brings one back."),
                    'NoDataSource', [System.Management.Automation.ErrorCategory]::ObjectNotFound, $DatabaseId))
            return
        }
    }
    if (-not $All -and $sources.Count -gt 1)
    {
        $names = $sources.ForEach({ "$($_.name) ($($_.id))" }) -join ', '
        $Cmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                [System.InvalidOperationException]::new("The database $DatabaseId has several data sources: $names. Give the id of one of them with $Parameter."),
                'SeveralDataSources', [System.Management.Automation.ErrorCategory]::InvalidArgument, $DatabaseId))
        return
    }
    $sources.ForEach({ [string]$_.id })
}
