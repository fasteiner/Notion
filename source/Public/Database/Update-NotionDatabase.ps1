function Update-NotionDatabase
{
    <#
    .SYNOPSIS
        Changes a Notion database.

    .DESCRIPTION
        The Update-NotionDatabase function changes the title, description, properties (columns), icon or cover of
        a database. It can also move the database to the trash or back. Only what is given is changed.

        If one of the values cannot be used, the function writes an error and changes nothing.

        Locking a database is not possible: with the version of the API that this module uses, Notion ignores
        it without an error.

    .PARAMETER DatabaseId
        The ID of the database to change. IDs and databases can be piped in.

    .PARAMETER Title
        The new title: a text or rich text objects. Other plain values, such as a number, become a text.
        An empty text clears the title, $null changes nothing.

    .PARAMETER Properties
        The properties to add or change as a hashtable: the name of the property and its definition.
        A definition that is $null is an error and nothing is changed: it often comes from a command that failed.
        To remove a property with its values, use Remove-NotionDatabaseProperty.

        The options of a select, multi-select or status property replace the existing ones: an option that is not
        in the list is removed, without a question. See the last example for adding an option.

    .PARAMETER Description
        The new description, like the title. An empty text clears the description, $null changes nothing.

    .PARAMETER Icon
        The new icon: an emoji, the URL of an image or an icon object. $null removes the icon.

    .PARAMETER Cover
        The new cover: the URL of an image or a file object. $null removes the cover.

    .PARAMETER IsInline
        $true shows the database within the content of its page, $false as a page of its own.

    .PARAMETER InTrash
        $true moves the database to the trash after a confirmation, $false brings it back.

    .INPUTS
        [notion_database], [string]

    .OUTPUTS
        [notion_database]
        The changed database. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Update-NotionDatabase -DatabaseId $databaseId -Title "Grocery List" -Properties @{ Price = @{ type = "number"; number = @{ format = "euro" } } }

        Changes the title and adds the property "Price" or changes its format.

    .EXAMPLE
        Get-NotionDatabase -DatabaseId $databaseId | Remove-NotionDatabaseProperty -Property "Price"

        Removes the property "Price" after a confirmation. Update-NotionDatabase never removes a property.

    .EXAMPLE
        $aisle = (Get-NotionDatabase -DatabaseId $databaseId -ErrorAction Stop).properties["Aisle"]
        if ($aisle.type -ne 'select') { throw 'There is no select property Aisle.' }
        $options = @($aisle.select.options).Where({ $_ }) + @{ name = "Fruit" }
        Update-NotionDatabase -DatabaseId $databaseId -Properties @{ Aisle = @{ type = "select"; select = @{ options = $options } } }

        Adds the option "Fruit" to the select property "Aisle" and keeps the options it has. The name in
        properties["..."] is case-sensitive. Without the check, a wrong name or type would remove all other options.

    .LINK
        https://developers.notion.com/reference/update-a-database
    #>
    [Alias('Edit-NotionDatabase')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_database])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the database to change")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId,

        [Parameter(HelpMessage = "The new title of the database")]
        [AllowNull()]
        [AllowEmptyString()]
        [AllowEmptyCollection()]
        [object[]]$Title,

        [Parameter(HelpMessage = "The properties to add or change")]
        [hashtable]$Properties = @{},

        [Parameter(HelpMessage = "The new description of the database")]
        [AllowNull()]
        [AllowEmptyString()]
        [AllowEmptyCollection()]
        [object[]]$Description,

        [Parameter(HelpMessage = "The new icon, null removes the icon")]
        [AllowNull()]
        [object]$Icon,

        [Parameter(HelpMessage = "The new cover, null removes the cover")]
        [AllowNull()]
        [object]$Cover,

        [Parameter(HelpMessage = "True shows the database within the content of its page")]
        [bool]$IsInline,

        [Parameter(HelpMessage = "True moves the database to the trash, false brings it back")]
        [bool]$InTrash
    )

    begin
    {
        # "Yes to All" counts for all databases of the pipeline
        $trashAnswer = @{}
    }
    process
    {
        $body = @{}
        try
        {
            if ($null -ne $Title)
            {
                $body.title = @(ConvertTo-NotionTextRequest -Text $Title)
            }
            if ($null -ne $Description)
            {
                $body.description = @(ConvertTo-NotionTextRequest -Text $Description)
            }
            if ($PSBoundParameters.ContainsKey('Icon'))
            {
                $body.icon = ConvertTo-NotionImageRequest -Value $Icon
            }
            if ($PSBoundParameters.ContainsKey('Cover'))
            {
                $body.cover = ConvertTo-NotionImageRequest -Value $Cover -Cover
            }
            $databaseProperties = [notion_databaseproperties]::ConvertFromObject($Properties)
            $request = $databaseProperties.ToRequest()
        }
        catch
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The database $DatabaseId was not changed. $($_.Exception.Message)", $_.Exception),
                    'InvalidDatabase', [System.Management.Automation.ErrorCategory]::InvalidArgument, $DatabaseId))
            return
        }
        # Notion would remove the property with all of its values
        $empty = $databaseProperties.GetRemovals() | Sort-Object
        if ($empty)
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The database $DatabaseId was not changed. The definition of these properties is `$null, maybe because the command that creates it failed: $($empty -join ', '). To remove a property with its values, use Remove-NotionDatabaseProperty."),
                    'PropertyIsNull', [System.Management.Automation.ErrorCategory]::InvalidArgument, $DatabaseId))
            return
        }
        if ($PSBoundParameters.ContainsKey('IsInline'))
        {
            $body.is_inline = $IsInline
        }
        if ($PSBoundParameters.ContainsKey('InTrash'))
        {
            $body.in_trash = $InTrash
        }
        $skipped = $databaseProperties.GetSkipped()
        if ($skipped)
        {
            Write-Warning "These properties cannot be changed with this module: $(($skipped | Sort-Object) -join ', ')"
        }
        if ($body.Count -eq 0 -and $request.get_Count() -eq 0)
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("There is nothing to change for the database $DatabaseId."),
                    'NothingToChange', [System.Management.Automation.ErrorCategory]::InvalidArgument, $DatabaseId))
            return
        }

        $target = "Database $DatabaseId"
        if ($request.get_Count() -gt 0)
        {
            $body.properties = $request
        }
        if ($body.in_trash -and -not (Confirm-NotionHighImpact -Cmdlet $PSCmdlet -Target $target -Action 'Move to trash' -Answer $trashAnswer))
        {
            return
        }
        $changes = ($body.Keys.Where({ -not ($_ -eq 'in_trash' -and $InTrash) }) | Sort-Object) -join ', '
        if ($changes -and -not $PSCmdlet.ShouldProcess($target, "Change $changes"))
        {
            return
        }
        $response = Invoke-NotionApiCall -method PATCH -uri "/databases/$DatabaseId" -body $body
        if ($null -ne $response)
        {
            $result = [notion_database]::ConvertFromObject($response)
            Write-NotionGroupWarning -Property $databaseProperties -Database $result
            $result
        }
    }
}
