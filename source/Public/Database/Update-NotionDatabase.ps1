function Update-NotionDatabase
{
    <#
    .SYNOPSIS
        Changes a Notion database.

    .DESCRIPTION
        The Update-NotionDatabase function changes the title, description, properties (columns), icon or cover of
        a database. It can also move the database to the trash or back. Only what is given is changed.

        If one of the values cannot be used, the function writes an error and changes nothing.

    .PARAMETER DatabaseId
        The ID of the database to change. Databases can be piped in.

    .PARAMETER Title
        The new title: a text or rich text objects. An empty text clears the title.

    .PARAMETER Properties
        The properties to add or change as a hashtable: the name of the property and its definition.
        A property with the value $null is removed, together with its values on all pages. This is confirmed for
        each property.

    .PARAMETER Description
        The new description: a text or rich text objects. An empty text clears the description.

    .PARAMETER Icon
        The new icon: an emoji, the URL of an image or an icon object. $null removes the icon.

    .PARAMETER Cover
        The new cover: the URL of an image or a file object. $null removes the cover.

    .PARAMETER IsInline
        $true shows the database within the content of its page, $false as a page of its own.

    .PARAMETER InTrash
        $true moves the database to the trash after a confirmation, $false brings it back.

    .INPUTS
        [notion_database]

    .OUTPUTS
        [notion_database]
        The changed database. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Update-NotionDatabase -DatabaseId $id -Title "Grocery List" -Properties @{ Price = @{ type = "number"; number = @{ format = "euro" } } }

        Changes the title and adds the property "Price" or changes its format.

    .EXAMPLE
        Get-NotionDatabase -DatabaseId $id | Update-NotionDatabase -Properties @{ Price = $null } -Confirm:$false

        Removes the property "Price" from the piped database without asking.

    .LINK
        https://developers.notion.com/reference/update-a-database
    #>
    [Alias('Edit-NotionDatabase')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_database])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the database to change")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId,

        [Parameter(HelpMessage = "The new title of the database")]
        [AllowNull()]
        [AllowEmptyString()]
        [AllowEmptyCollection()]
        [object[]]$Title,

        [Parameter(HelpMessage = "The properties to add or change, null removes a property")]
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

    process
    {
        $body = @{}
        try
        {
            if ($PSBoundParameters.ContainsKey('Title'))
            {
                $body.title = [notion_database]::GetTextRequest($Title)
            }
            if ($PSBoundParameters.ContainsKey('Description'))
            {
                $body.description = [notion_database]::GetTextRequest($Description)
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
        foreach ($name in $databaseProperties.GetRemovals())
        {
            if (-not (Confirm-NotionHighImpact -Target "Property '$name' of database $DatabaseId" -Action 'Remove the property and all its values'))
            {
                $request.Remove($name)
            }
        }
        if ($request.get_Count() -gt 0)
        {
            $body.properties = $request
        }
        if ($body.Count -eq 0)
        {
            return
        }
        $action = "Change $(($body.Keys | Sort-Object) -join ', ')"
        $confirmed = $body.in_trash ? (Confirm-NotionHighImpact -Target $target -Action $action) : $PSCmdlet.ShouldProcess($target, $action)
        if (-not $confirmed)
        {
            return
        }
        $response = Invoke-NotionApiCall -method PATCH -uri "/databases/$DatabaseId" -body $body
        if ($null -ne $response)
        {
            [notion_database]::ConvertFromObject($response)
        }
    }
}
