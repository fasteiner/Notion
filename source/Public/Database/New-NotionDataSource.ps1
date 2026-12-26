function New-NotionDataSource
{
    <#
    .SYNOPSIS
        Adds a data source to a Notion database.

    .DESCRIPTION
        Adds another table with its own columns and pages to a database. Notion also creates a table view for it.

        From then on, the database has several data sources, and Notion refuses the commands that need exactly one:
        Get-NotionDatabase, Update-NotionDatabase and Get-NotionDatabaseEntry -DatabaseId. Use Get-NotionDataSource,
        Update-NotionDataSource and Get-NotionDatabaseEntry -DataSourceId instead. This stays so even if the new data
        source is moved to the trash, so the command asks first; use -Confirm:$false in a script.

        A new database (New-NotionDatabase) already has its first data source.

    .PARAMETER DatabaseId
        The ID of the database that gets the data source. Databases can be piped in.

    .PARAMETER Title
        The title of the data source: text or rich text objects.

    .PARAMETER Properties
        The columns, as for New-NotionDatabase. One of them has to be of the type title.
        Without it, the data source has only the title column "Name".

    .PARAMETER Icon
        The icon of the data source: an emoji, a URL or an icon object.

    .INPUTS
        [notion_database], [string]

    .OUTPUTS
        [notion_data_source]
        The new data source. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        New-NotionDataSource -DatabaseId "12345678-90ab-cdef-1234-567890abcdef" -Title "Archive" -WhatIf

        Shows what would be added and changes nothing.

    .EXAMPLE
        $properties = @{
            Name  = New-NotionTitleDatabaseProperty
            Price = New-NotionNumberDatabaseProperty -Format "euro"
        }
        New-NotionDataSource -DatabaseId "12345678-90ab-cdef-1234-567890abcdef" -Title "Recipes" -Properties $properties

        Adds a data source with two columns.

    .LINK
        https://developers.notion.com/reference/create-a-data-source
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType([notion_data_source])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the database that gets the data source")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId,

        [Parameter(Position = 1, HelpMessage = "The title of the data source")]
        [object[]]$Title,

        [Parameter(Position = 2, HelpMessage = "The columns of the data source")]
        [hashtable]$Properties = @{ Name = @{ type = 'title'; title = @{} } },

        [Parameter(HelpMessage = "The icon of the data source, e.g. an emoji")]
        [object]$Icon
    )

    process
    {
        try
        {
            $columns = [notion_databaseproperties]::ConvertFromObject($Properties)
            if ($columns.GetRemovals())
            {
                throw "A new data source cannot have a property without a definition: $($columns.GetRemovals() -join ', ')"
            }
            $body = ConvertTo-NotionDatabaseRequest -Parameter $PSBoundParameters -New
            $body.parent = [notion_database_parent]::new($DatabaseId).ToRequest()
            $body.properties = $columns.ToRequest()
        }
        catch
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The data source was not created. $($_.Exception.Message)", $_.Exception),
                    'InvalidDataSource', [System.Management.Automation.ErrorCategory]::InvalidArgument, $DatabaseId))
            return
        }
        $skipped = $columns.GetSkipped()
        if ($skipped)
        {
            Write-Warning "These properties cannot be created with this module: $(($skipped | Sort-Object) -join ', ')"
        }

        if (-not $PSCmdlet.ShouldProcess("Database $DatabaseId", "Add data source '$(-join $body.title.text.content)'"))
        {
            return
        }
        if (-not (Resolve-NotionRelationTarget -Request $body.properties -Cmdlet $PSCmdlet))
        {
            return
        }
        $response = Invoke-NotionApiCall -Uri "/data_sources" -Method POST -Body $body -APIVersion $script:NotionDataSourceVersion
        if ($null -ne $response)
        {
            $result = [notion_data_source]::ConvertFromObject($response) | Register-NotionReadRelation
            Write-NotionGroupWarning -Property $columns -Database $result
            $result
        }
    }
}
