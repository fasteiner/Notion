function Edit-NotionDatabase
{
    <#
    .SYNOPSIS
        Edit the properties, title, and description of an existing Notion database.

    .DESCRIPTION
        The Edit-NotionDatabase function allows you to edit the properties, title, and description of an existing Notion database.

    .PARAMETER DatabaseId
        The ID of the Notion database to be edited. Databases can be piped in.

    .PARAMETER title
        An array of objects / a single object or string representing the title of the database. Each object can be a string or a rich_text object.

    .PARAMETER properties
        A hashtable representing the properties of the database. A property with the value $null is removed,
        together with its values on all pages; this is confirmed for each property (-Confirm:$false: not asked).

    .PARAMETER description
        An array of objects / a single object or string representing the description of the database. Each object can be a string or a rich_text object.

    .OUTPUTS
        [notion_database]
        Returns the updated Notion database object.

    .EXAMPLE
        $title = "New Database Title"
        $properties = @{
            "Property1" = @{
                "type"   = "number"
                "number" = @{ "format" = "euro" }
            }
            "PropertyToRemove" = $null
        }
        $description = "This is a new description for the database."
        Edit-NotionDatabase -DatabaseId "your-database-id" -title $title -properties $properties -description $description

        This command overwrites the title and description and edits the properties of the specified Notion database.

    .EXAMPLE
        $database = Get-NotionDatabase -DatabaseId "your-database-id"
        $db_properties = $database.properties
        $db_properties.PropertyToRemove = $null
        Edit-NotionDatabase -DatabaseId "your-database-id" -properties $db_properties

        This command removes the "PropertyToRemove" property from the specified Notion database.

    .NOTES
        This function requires the Invoke-NotionAPICall function to make API calls to Notion.

    .LINK
        https://developers.notion.com/reference/patch-database
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_database])]
    param (
        [Alias("Id")]
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the database to edit")]
        [string]$DatabaseId,

        [Parameter(HelpMessage = "The new title of the database")]
        [AllowEmptyString()]
        [object[]]$Title,

        [Parameter(HelpMessage = "The properties-objects of the database; value null for removing properties")]
        [hashtable]$Properties,

        [Parameter(HelpMessage = "The new description of the database")]
        [AllowEmptyString()]
        [object[]]$Description
    )

    process
    {
        $body = @{}
        foreach ($name in 'Title', 'Description')
        {
            if ($PSBoundParameters.ContainsKey($name))
            {
                # An empty text clears the field
                $texts = @($PSBoundParameters[$name]).Where({ $_ })
                $body[$name.ToLower()] = @($texts ? ([rich_text]::ConvertFromObjects($texts) | Remove-NullValuesFromObject) : @())
            }
        }

        if ($Properties -and $Properties.get_Count() -gt 0)
        {
            # A copy, so that a column the user keeps does not change the given object
            $changes = [notion_databaseproperties]::new()
            try
            {
                # Everything is converted before the first question: a wrong value changes nothing.
                $converted = [notion_databaseproperties]::ConvertFromObject($Properties)
                $skipped = $converted.GetSkipped()
                $entries = @(foreach ($entry in $converted.GetEnumerator())
                    {
                        $value = $null -eq $entry.Value ? $null : [DatabasePropertiesBase]::ConvertFromObject($entry.Value)
                        [PSCustomObject]@{ Key = $entry.Key; Value = $value }
                    })
            }
            catch
            {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                        [System.ArgumentException]::new("The database $DatabaseId was not changed. $($_.Exception.GetBaseException().Message)", $_.Exception),
                        'InvalidDatabaseProperty', [System.Management.Automation.ErrorCategory]::InvalidData, $Properties))
                return
            }
            if ($skipped)
            {
                Write-Warning "These properties cannot be changed with the API and are left as they are: $($skipped -join ', ')"
            }
            foreach ($entry in $entries)
            {
                if ($null -ne $entry.Value)
                {
                    $changes.Add($entry.Key, $entry.Value)
                }
                elseif (Confirm-NotionPropertyRemoval -DatabaseId $DatabaseId -Property $entry.Key)
                {
                    $changes.MarkForRemoval($entry.Key)
                }
            }
            if ($changes.get_Count() -gt 0)
            {
                $request = $changes.ToRequest()
                if ($request.get_Count() -gt 0)
                {
                    $body.properties = $request
                }
            }
        }
        elseif ($body.Count -eq 0)
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("Nothing to change: give a title, a description or properties."),
                    'NothingToChange', [System.Management.Automation.ErrorCategory]::InvalidArgument, $DatabaseId))
            return
        }

        if ($body.Count -gt 0 -and $PSCmdlet.ShouldProcess("Database $DatabaseId", "Edit $(($body.Keys | Sort-Object) -join ', ')"))
        {
            $response = Invoke-NotionApiCall -method PATCH -uri "/databases/$DatabaseId" -body $body
            if ($response)
            {
                [notion_database]::ConvertFromObject($response)
            }
        }
    }
}
