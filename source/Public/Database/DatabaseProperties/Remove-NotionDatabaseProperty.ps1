function Remove-NotionDatabaseProperty
{
    <#
    .SYNOPSIS
    Removes properties from a Notion database.

    .DESCRIPTION
    The Remove-NotionDatabaseProperty function removes properties (columns) from a Notion database.
    The values of a removed property are gone on every page of the database.

    All properties of a database are removed with one request: if Notion refuses one of them, none is removed.
    The title property of a database cannot be removed.

    .PARAMETER DatabaseId
    The ID of the Notion database that loses the properties. Databases can be piped in.

    .PARAMETER Property
    The names or IDs of the properties to remove. Names are case-sensitive.
    Property objects, as in the properties of a database, are accepted as well.

    .INPUTS
    [string], [DatabasePropertiesBase]
    The properties to remove from the database given with -DatabaseId.

    [notion_database]
    The databases that lose the properties given with -Property.

    .OUTPUTS
    [notion_database]
    The changed database. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
    Remove-NotionDatabaseProperty -DatabaseId "12345678-1234-1234-1234-1234567890ab" -Property "Score"

    Removes the property "Score" after a confirmation.

    .EXAMPLE
    "Score", "Category" | Remove-NotionDatabaseProperty -DatabaseId "12345678-1234-1234-1234-1234567890ab" -WhatIf

    Shows which properties would be removed and changes nothing.

    .EXAMPLE
    Get-NotionDatabase -DatabaseId "12345678-1234-1234-1234-1234567890ab" | Remove-NotionDatabaseProperty -Property "Score" -Confirm:$false

    Removes the property from the piped database without asking.

    .LINK
    https://developers.notion.com/reference/update-property-schema-object
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType([notion_database])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the database to remove the property from")]
        [Alias("Id")]
        [string]$DatabaseId,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipeline = $true, HelpMessage = "The name or ID of the property to remove")]
        [object[]]$Property
    )

    begin
    {
        $removals = [ordered]@{}
    }
    process
    {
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
            if ($removals.Contains($DatabaseId) -and $removals[$DatabaseId].ContainsKey($name))
            {
                continue
            }
            if ($PSCmdlet.ShouldProcess("Property '$name' of database $DatabaseId", 'Remove the property and all its values'))
            {
                if (-not $removals.Contains($DatabaseId))
                {
                    $removals[$DatabaseId] = [notion_databaseproperties]::new()
                }
                $removals[$DatabaseId].MarkForRemoval($name)
            }
        }
    }
    end
    {
        foreach ($id in $removals.Keys)
        {
            $response = Invoke-NotionApiCall -method PATCH -uri "/databases/$id" -body @{ properties = $removals[$id] }
            if ($response)
            {
                [notion_database]::ConvertFromObject($response) | Register-NotionReadRelation
            }
        }
    }
}
