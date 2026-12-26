function Update-NotionDataSource
{
    <#
    .SYNOPSIS
        Changes a Notion data source.

    .DESCRIPTION
        Changes the title, the icon and the columns of a data source, or moves it to the trash. Only what is given is
        changed. The description and the cover belong to the database.

    .PARAMETER DataSourceId
        The ID of the data source to change. Data sources can be piped in.

    .PARAMETER Title
        The new title: text or rich text objects. An empty text removes it.

    .PARAMETER Properties
        The columns to add or to change, as for Update-NotionDatabase. $null removes a column with all its values; the
        command asks before it does that.

    .PARAMETER Icon
        The new icon: an emoji, a URL or an icon object. $null removes it.

    .PARAMETER InTrash
        $true moves the data source to the trash after a confirmation, $false brings it back.

    .INPUTS
        [notion_data_source], [string]

    .OUTPUTS
        [notion_data_source]
        The changed data source. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Update-NotionDataSource -DataSourceId "12345678-90ab-cdef-1234-567890abcdef" -Title "Archive 2026"

        Changes the title.

    .EXAMPLE
        $properties = @{
            Price = @{ name = "Cost" }
            Done  = New-NotionCheckboxDatabaseProperty
            Old   = $null
        }
        Update-NotionDataSource -DataSourceId "12345678-90ab-cdef-1234-567890abcdef" -Properties $properties -WhatIf

        Shows what would happen: the column "Price" is renamed, "Done" is added and "Old" is removed.

    .LINK
        https://developers.notion.com/reference/update-a-data-source
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_data_source])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the data source to change")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DataSourceId,

        [Parameter(HelpMessage = "The new title of the data source")]
        [AllowNull()]
        [AllowEmptyString()]
        [AllowEmptyCollection()]
        [object[]]$Title,

        [Parameter(HelpMessage = "The columns to add or change, null removes a column")]
        [hashtable]$Properties = @{},

        [Parameter(HelpMessage = "The new icon, null removes the icon")]
        [AllowNull()]
        [object]$Icon,

        [Parameter(HelpMessage = "True moves the data source to the trash, false brings it back")]
        [bool]$InTrash
    )

    begin
    {
        # "Yes to All" counts for all data sources of the pipeline
        $removeAnswer = @{}
        $trashAnswer = @{}
    }
    process
    {
        $target = "Data source $DataSourceId"
        $body = @{}
        try
        {
            if ($null -ne $Title)
            {
                $body.title = @(ConvertTo-NotionTextRequest -Text $Title)
            }
            if ($PSBoundParameters.ContainsKey('Icon'))
            {
                $body.icon = ConvertTo-NotionImageRequest -Value $Icon
            }
            $columns = [notion_databaseproperties]::ConvertFromObject($Properties)
            $request = $columns.ToRequest()
        }
        catch
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The data source $DataSourceId was not changed. $($_.Exception.Message)", $_.Exception),
                    'InvalidDataSource', [System.Management.Automation.ErrorCategory]::InvalidArgument, $DataSourceId))
            return
        }
        if ($PSBoundParameters.ContainsKey('InTrash'))
        {
            $body.in_trash = $InTrash
        }
        $skipped = $columns.GetSkipped()
        if ($skipped)
        {
            Write-Warning "These properties cannot be changed with this module: $(($skipped | Sort-Object) -join ', ')"
        }
        if ($body.Count -eq 0 -and $request.get_Count() -eq 0)
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("There is nothing to change for the data source $DataSourceId."),
                    'NothingToChange', [System.Management.Automation.ErrorCategory]::InvalidArgument, $DataSourceId))
            return
        }

        foreach ($name in $columns.GetRemovals())
        {
            if (-not (Confirm-NotionHighImpact -Cmdlet $PSCmdlet -Target "Property '$name' of data source $DataSourceId" -Action 'Remove the property and all its values' -Answer $removeAnswer))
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
        if ($body.in_trash -and -not (Confirm-NotionHighImpact -Cmdlet $PSCmdlet -Target $target -Action 'Move to trash' -Answer $trashAnswer))
        {
            return
        }
        $changes = ($body.Keys.Where({ -not ($_ -eq 'in_trash' -and $InTrash) }) | Sort-Object) -join ', '
        if ($changes -and -not $PSCmdlet.ShouldProcess($target, "Change $changes"))
        {
            return
        }
        $response = Invoke-NotionApiCall -Uri "/data_sources/$DataSourceId" -Method PATCH -Body $body -APIVersion $script:NotionDataSourceVersion
        if ($null -ne $response)
        {
            $result = [notion_data_source]::ConvertFromObject($response)
            Write-NotionGroupWarning -Property $columns -Database $result
            $result
        }
    }
}
