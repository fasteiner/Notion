function New-NotionRelationDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for a relation to another database.

    .DESCRIPTION
        The New-NotionRelationDatabaseProperty function makes the definition of a property (column) of the type "relation".
        A relation of the type dual_property also appears in the other database.
        Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .PARAMETER DatabaseId
        The ID of the other database. A database can be piped in.

    .PARAMETER DataSourceId
        The ID of the other data source, for a database with several. A data source can be piped in.

    .PARAMETER RelationType
        single_property: only this database shows the relation. dual_property: both databases show it.
        The default is single_property, or dual_property if a matching property is given.

    .PARAMETER SyncedPropertyId
        The ID of the matching property in the other database, for dual_property.

    .PARAMETER SyncedPropertyName
        The name of the matching property in the other database, for dual_property.

    .INPUTS
        [notion_database], [notion_data_source]

    .OUTPUTS
        [notion_relation_database_property]

    .EXAMPLE
        Get-NotionDatabase -DatabaseId $databaseId | New-NotionRelationDatabaseProperty

        Makes a relation to the piped database.

    .EXAMPLE
        New-NotionRelationDatabaseProperty -DatabaseId $databaseId -RelationType dual_property

        Makes a relation that also appears in the other database.

    .EXAMPLE
        New-NotionRelationDatabaseProperty -DataSourceId "12345678-90ab-cdef-1234-567890abcdef"

        Makes a relation to one data source of a database.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding(DefaultParameterSetName = 'Database')]
    [OutputType([notion_relation_database_property])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = 'Database', ValueFromPipelineByPropertyName = $true)]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId,

        [Parameter(Mandatory = $true, ParameterSetName = 'DataSource')]
        [ValidateNotNullOrEmpty()]
        [string]$DataSourceId,

        [Parameter()]
        [notion_database_relation_type]$RelationType,

        [Parameter()]
        [string]$SyncedPropertyId,

        [Parameter()]
        [string]$SyncedPropertyName
    )

    begin
    {
        $found = $false
    }
    process
    {
        $found = $true
        # Only a relation that both databases show has a matching property
        $synced = $SyncedPropertyId -or $SyncedPropertyName
        $type = $PSBoundParameters.ContainsKey('RelationType') ? $RelationType : ($synced ? 'dual_property' : 'single_property')
        if ($synced -and $type -eq 'single_property')
        {
            # Not ThrowTerminatingError: within if, $( ) or a function that would end only the innermost statement, and the
            # value would be $null, which removes or clears something in Notion. Without the preference, -ErrorAction
            # SilentlyContinue would ignore the throw.
            $ErrorActionPreference = 'Stop'
            throw [System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("-SyncedPropertyId and -SyncedPropertyName need the relation type dual_property."),
                    "SyncedPropertyNeedsDual,$($MyInvocation.MyCommand.Name)", [System.Management.Automation.ErrorCategory]::InvalidArgument, ($DatabaseId ? $DatabaseId : $DataSourceId))
        }
        # A data source from the pipeline has an id like a database
        $sourceId = $MyInvocation.ExpectingInput -and $_ -is [notion_data_source] ? $_.id : $DataSourceId
        $property = [notion_relation_database_property]::new(($sourceId ? $null : $DatabaseId), $type, $SyncedPropertyId, $SyncedPropertyName)
        if ($sourceId)
        {
            $property.relation.data_source_id = $sourceId
        }
        $property
    }
    end
    {
        if (-not $found)
        {
            # Nothing was piped in, for example because the database could not be read. Without an error the definition
            # would be $null, and Update-NotionDatabase removes a property that is $null.
            $ErrorActionPreference = 'Stop'
            throw [System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("A relation needs the other database, but nothing was piped in."),
                    "DatabaseMissing,$($MyInvocation.MyCommand.Name)", [System.Management.Automation.ErrorCategory]::InvalidArgument, $null)
        }
    }
}
