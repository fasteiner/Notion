function Remove-NotionDatabaseProperty
{
    <#
    .SYNOPSIS
    Removes properties from a Notion database or data source.

    .DESCRIPTION
    The Remove-NotionDatabaseProperty function removes properties (columns) from a Notion database or data source.
    The values of a removed property are gone on every page.

    All properties of a database are removed with one request: if Notion refuses one of them, none is removed.
    The title property of a database cannot be removed.

    .PARAMETER DatabaseId
    The ID of the Notion database that loses the properties. Databases can be piped in.

    .PARAMETER DataSourceId
    The ID of the data source that loses the properties, for a database with several data sources. Data sources can be
    piped in.

    .PARAMETER Property
    The names or IDs of the properties to remove. Names are case-sensitive.
    Property objects, as in the properties of a database, are accepted as well.

    .INPUTS
    [string], [DatabasePropertiesBase]
    The properties to remove from the database given with -DatabaseId.

    [notion_database]
    The databases that lose the properties given with -Property.

    [notion_data_source]
    The data sources that lose the properties given with -Property.

    .OUTPUTS
    [notion_database]
    The changed database. Nothing with -WhatIf, and nothing if the request failed.

    [notion_data_source]
    The changed data source, if one was given.

    .EXAMPLE
    Remove-NotionDatabaseProperty -DatabaseId "12345678-1234-1234-1234-1234567890ab" -Property "Score"

    Removes the property "Score" after a confirmation.

    .EXAMPLE
    "Score", "Category" | Remove-NotionDatabaseProperty -DatabaseId "12345678-1234-1234-1234-1234567890ab" -WhatIf

    Shows which properties would be removed and changes nothing.

    .EXAMPLE
    Get-NotionDatabase -DatabaseId "12345678-1234-1234-1234-1234567890ab" | Remove-NotionDatabaseProperty -Property "Score" -Confirm:$false

    Removes the property from the piped database without asking.

    .EXAMPLE
    Remove-NotionDatabaseProperty -DataSourceId "12345678-1234-1234-1234-1234567890ab" -Property "Score"

    Removes the property "Score" from one data source of a database, after a confirmation.

    .LINK
    https://developers.notion.com/reference/update-property-schema-object
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High', DefaultParameterSetName = 'Database')]
    [OutputType([notion_database], [notion_data_source])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = 'Database', ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the database to remove the property from")]
        [Alias("Id")]
        [string]$DatabaseId,

        [Parameter(Mandatory = $true, ParameterSetName = 'DataSource', HelpMessage = "The ID of the data source to remove the property from")]
        [ValidateNotNullOrEmpty()]
        [string]$DataSourceId,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipeline = $true, HelpMessage = "The name or ID of the property to remove")]
        [object[]]$Property
    )

    begin
    {
        $removals = [ordered]@{}
    }
    process
    {
        # A piped data source has an id like a database
        $isDataSource = $DataSourceId -or ($MyInvocation.ExpectingInput -and $_ -is [notion_data_source])
        $id = $DataSourceId ? $DataSourceId : $DatabaseId
        $kind = $isDataSource ? 'data source' : 'database'
        $target = ($isDataSource ? '/data_sources/' : '/databases/') + $id
        foreach ($item in $Property)
        {
            $name = if ($item -is [DatabasePropertiesBase])
            {
                $item.id ? $item.id : $item.name
            }
            elseif ($item -is [string])
            {
                $item
            }
            if (-not $name)
            {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                        [System.ArgumentException]::new("'$item' is neither the name or ID of a property nor a property object."),
                        'NotADatabaseProperty', [System.Management.Automation.ErrorCategory]::InvalidArgument, $item))
                continue
            }
            if ($removals.Contains($target) -and $removals[$target].ContainsKey($name))
            {
                continue
            }
            if ($PSCmdlet.ShouldProcess("Property '$name' of $kind $id", 'Remove the property and all its values'))
            {
                if (-not $removals.Contains($target))
                {
                    $removals[$target] = [notion_databaseproperties]::new()
                }
                $removals[$target].MarkForRemoval($name)
            }
        }
    }
    end
    {
        foreach ($uri in $removals.Keys)
        {
            $isDataSource = $uri.StartsWith('/data_sources/')
            $version = $isDataSource ? @{ APIVersion = $script:NotionDataSourceVersion } : @{}
            $response = Invoke-NotionApiCall -Method PATCH -Uri $uri -Body @{ properties = $removals[$uri] } @version
            if ($response)
            {
                $result = $isDataSource ? [notion_data_source]::ConvertFromObject($response) : [notion_database]::ConvertFromObject($response)
                $result | Register-NotionReadRelation
            }
        }
    }
}
