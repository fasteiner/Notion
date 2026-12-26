function Resolve-NotionRelationTarget
{
    <#
    .SYNOPSIS
        Replaces the database of relation columns with its data source.

    .DESCRIPTION
        With the API version of data sources, Notion takes only a data source as the target of a relation column. Where a
        request has only the id of the database, this function finds the data source and puts it in its place. It
        changes the request, not the objects of the caller. If a data source cannot be found, the error is written in the name of the
        calling command, which has to stop.

    .PARAMETER Request
        The columns as [notion_databaseproperties].ToRequest() returns them.

    .PARAMETER Cmdlet
        The $PSCmdlet of the calling command.

    .EXAMPLE
        if (-not (Resolve-NotionRelationTarget -Request $body.properties -Cmdlet $PSCmdlet)) { return }

        Goes on only if the target of every relation is known.

    .OUTPUTS
        [bool]
        False if a data source was not found.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The converted columns")]
        [AllowEmptyCollection()]
        [hashtable]$Request,

        [Parameter(Mandatory = $true, HelpMessage = "The PSCmdlet of the calling command")]
        [System.Management.Automation.PSCmdlet]$Cmdlet
    )

    $found = @{}
    # get_Values: a column can be named "Values"
    foreach ($definition in $Request.get_Values())
    {
        $relation = $definition.relation
        if (-not $relation.database_id)
        {
            continue
        }
        $databaseId = $relation.database_id
        if (-not $found.ContainsKey($databaseId))
        {
            $id = Resolve-NotionDataSource -DatabaseId $databaseId -Cmdlet $Cmdlet -Parameter 'New-NotionRelationDatabaseProperty -DataSourceId'
            if (-not $id)
            {
                return $false
            }
            $found[$databaseId] = $id
        }
        $relation.Remove('database_id')
        $relation.data_source_id = $found[$databaseId]
    }
    return $true
}
