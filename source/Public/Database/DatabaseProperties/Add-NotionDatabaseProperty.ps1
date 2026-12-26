function Add-NotionDatabaseProperty
{
    <#
    .SYNOPSIS
        Adds properties to a Notion database.

    .DESCRIPTION
        The Add-NotionDatabaseProperty function adds properties (columns) to a database. All properties of a
        database are added with one request: if Notion refuses one of them, none is added. If one definition
        cannot be used, nothing is sent at all.

        If the database already has a property with this name (upper and lower case count as the same) or ID, the
        function writes an error and adds nothing to this database: Notion would change the existing property, and its options or values could be lost.
        Use Update-NotionDatabase to change a property.

    .PARAMETER DatabaseId
        The ID of the database that gets the properties. Databases can be piped in.

    .PARAMETER Property
        The definition of the property, see New-NotionDatabaseProperty. A hashtable works as well, and so does a
        property of another database: its configuration is copied without the IDs.

    .PARAMETER PropertyName
        The name of the property.

    .PARAMETER PropertyDescription
        The description of the property. It replaces the one of the definition, $null is the same as not given.

    .INPUTS
        [notion_database]
        The databases that get the property given with -Property and -PropertyName.

        Objects with the properties PropertyName and Property, and possibly PropertyDescription
        The properties for the database given with -DatabaseId.

    .OUTPUTS
        [notion_database]
        The changed database. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "Price" -Property (New-NotionNumberDatabaseProperty -Format euro) -PropertyDescription "Net price"

        Adds the property "Price" with a description.

    .EXAMPLE
        [pscustomobject]@{ PropertyName = "Score"; Property = New-NotionNumberDatabaseProperty },
        [pscustomobject]@{ PropertyName = "Category"; Property = New-NotionSelectDatabaseProperty -Name "A", "B" } |
            Add-NotionDatabaseProperty -DatabaseId $databaseId

        Adds two properties with one request.

    .LINK
        https://developers.notion.com/reference/update-property-schema-object
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_database])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the database to add the property to")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId,

        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The definition of the property")]
        [object]$Property,

        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The name of the property")]
        [ValidateNotNullOrEmpty()]
        [string]$PropertyName,

        [Parameter(ValueFromPipelineByPropertyName = $true, HelpMessage = "The description of the property")]
        [AllowNull()]
        [object]$PropertyDescription
    )

    begin
    {
        # The ID of the database: the definitions by name
        $additions = [ordered]@{}
        $failed = $false
    }
    process
    {
        try
        {
            $definition = [DatabasePropertiesBase]::ConvertFromObject($Property)
            if (-not $definition.CanWrite())
            {
                throw "Notion does not let this module create a property of this type."
            }
            if (-not $additions.Contains($DatabaseId))
            {
                $additions[$DatabaseId] = [ordered]@{}
            }
            if ($additions[$DatabaseId].Contains($PropertyName))
            {
                throw "The name was given twice."
            }

            # Only the configuration: IDs belong to the database a definition was read from
            $request = $definition.ToRequest()
            [DatabasePropertiesBase]::AddDescription($request, $definition)
            if ($null -ne $PropertyDescription)
            {
                [DatabasePropertiesBase]::AddDescription($request, @{ description = "$PropertyDescription" })
            }
            $type = "$($definition.type)"
            $lost = [System.Collections.Generic.List[string]]::new()
            $number = 0
            foreach ($option in $request[$type].options)
            {
                $option.Remove('id')
                # ToRequest() leaves out a group that was renamed in Notion
                $source = $definition.$type.options[$number++]
                if ($source.group -and -not $option.group)
                {
                    $lost.Add("$($source.name) ($($source.group))")
                }
            }
            if ($lost.Count -gt 0)
            {
                Write-Warning "Notion takes only the groups To-do, In progress and Complete. It chooses the group of these options of the property '$PropertyName': $($lost -join ', ')"
            }
            if ($definition.id -and $type -eq 'relation')
            {
                $kind = "$($definition.relation.type)"
                $request.relation[$kind] = @{}
            }
            $additions[$DatabaseId].Add($PropertyName, $request)
        }
        catch
        {
            $failed = $true
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The property '$PropertyName' cannot be added, so nothing is added. $($_.Exception.Message)", $_.Exception),
                    'InvalidDatabaseProperty', [System.Management.Automation.ErrorCategory]::InvalidArgument, $Property))
        }
    }
    end
    {
        if ($failed)
        {
            return
        }
        foreach ($id in $additions.Keys)
        {
            $request = $additions[$id]
            $current = Invoke-NotionApiCall -method GET -uri "/databases/$id"
            if ($null -eq $current)
            {
                continue
            }
            # Every database has a title property. Without properties the answer could not be read, and nobody
            # knows what would be overwritten. The class reads them in every form in which they can arrive.
            $existing = [notion_databaseproperties]::ConvertFromObject($current.properties)
            if ($existing.get_Count() -eq 0)
            {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                        [System.InvalidOperationException]::new("The properties of the database $id cannot be read. Nothing was added."),
                        'DatabaseNotReadable', [System.Management.Automation.ErrorCategory]::InvalidData, $id))
                continue
            }
            # Notion takes an ID in place of a name, encoded or not: "title" is the ID of the title property.
            # Names that differ only by case are possible in Notion, but easily mixed up in PowerShell.
            $taken = foreach ($entry in $existing.GetEnumerator())
            {
                $propertyId = [string]$entry.Value.id
                @($request.get_Keys()).Where({ $_ -ieq $entry.Key -or $_ -ceq $propertyId -or $_ -ceq [uri]::UnescapeDataString($propertyId) })
            }
            if ($taken)
            {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                        [System.InvalidOperationException]::new("The database $id already has a property with the name or ID: $(($taken | Sort-Object -Unique) -join ', '). Nothing was added. Use Update-NotionDatabase to change a property."),
                        'PropertyExists', [System.Management.Automation.ErrorCategory]::ResourceExists, $id))
                continue
            }
            if (-not $PSCmdlet.ShouldProcess("Database $id", "Add the properties: $(($request.get_Keys() | Sort-Object) -join ', ')"))
            {
                continue
            }
            $response = Invoke-NotionApiCall -method PATCH -uri "/databases/$id" -body @{ properties = $request }
            if ($null -ne $response)
            {
                [notion_database]::ConvertFromObject($response) | Register-NotionReadRelation
            }
        }
    }
}
