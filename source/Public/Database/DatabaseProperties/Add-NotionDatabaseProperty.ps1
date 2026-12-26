function Add-NotionDatabaseProperty
{
    <#
    .SYNOPSIS
        Adds properties to a Notion database.

    .DESCRIPTION
        The Add-NotionDatabaseProperty function adds properties (columns) to a database. All properties of a
        database are added with one request: if Notion refuses one of them, none is added.

        If the database already has a property with this name, the function writes an error and adds nothing to
        this database: Notion would change the existing property, and its options or values could be lost.
        Use Update-NotionDatabase to change a property.

    .PARAMETER DatabaseId
        The ID of the database that gets the properties. Databases can be piped in.

    .PARAMETER Property
        The definition of the property, see New-NotionDatabaseProperty. A hashtable with "type" works as well.

    .PARAMETER PropertyName
        The name of the property.

    .INPUTS
        [notion_database]
        The databases that get the property given with -Property and -PropertyName.

        Objects with the properties PropertyName and Property
        The properties for the database given with -DatabaseId.

    .OUTPUTS
        [notion_database]
        The changed database. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Add-NotionDatabaseProperty -DatabaseId $databaseId -PropertyName "Price" -Property (New-NotionNumberDatabaseProperty -Format euro)

        Adds the property "Price".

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
        [string]$PropertyName
    )

    begin
    {
        $additions = [ordered]@{}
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
                $additions[$DatabaseId] = [notion_databaseproperties]::new()
            }
            $additions[$DatabaseId].Add($PropertyName, $definition)
        }
        catch
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The property '$PropertyName' was not added. $($_.Exception.Message)", $_.Exception),
                    'InvalidDatabaseProperty', [System.Management.Automation.ErrorCategory]::InvalidArgument, $Property))
        }
    }
    end
    {
        foreach ($id in $additions.Keys)
        {
            $request = $additions[$id].ToRequest()
            if ($request.get_Count() -eq 0)
            {
                continue
            }
            $current = Invoke-NotionApiCall -method GET -uri "/databases/$id"
            if ($null -eq $current)
            {
                continue
            }
            # Notion takes an ID in place of a name, "title" for example is the ID of the title property
            $taken = foreach ($existing in $current.properties.PSObject.Properties.Value)
            {
                @($request.get_Keys()).Where({ $_ -ceq $existing.name -or $_ -ceq $existing.id })
            }
            if ($taken)
            {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                        [System.InvalidOperationException]::new("The database $id already has a property with the name or ID: $(($taken | Sort-Object) -join ', '). Nothing was added. Use Update-NotionDatabase to change a property."),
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
                [notion_database]::ConvertFromObject($response)
            }
        }
    }
}
