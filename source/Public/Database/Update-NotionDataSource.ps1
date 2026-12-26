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
        The columns to add or to change, as for Update-NotionDatabase. A definition that is $null is an error and nothing is
        changed: it often comes from a command that failed. To remove a column with its values, use
        Remove-NotionDatabaseProperty -DataSourceId.

    .PARAMETER Icon
        The new icon: an emoji, a URL or an icon object. $null removes the icon.
        A command that fails or finds nothing also gives $null: read the value first with -ErrorAction Stop and check it.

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
        }
        Update-NotionDataSource -DataSourceId "12345678-90ab-cdef-1234-567890abcdef" -Properties $properties -WhatIf

        Shows what would happen: the column "Price" is renamed and "Done" is added.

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

        [Parameter(HelpMessage = "The columns to add or change")]
        [hashtable]$Properties = @{},

        [Parameter(HelpMessage = "The new icon, null removes the icon")]
        [AllowNull()]
        [object]$Icon,

        [Parameter(HelpMessage = "True moves the data source to the trash, false brings it back")]
        [bool]$InTrash
    )

    begin
    {
        # "Yes to All" counts for the whole pipeline
        $answer = @{}
    }
    process
    {
        try
        {
            $body = ConvertTo-NotionDatabaseRequest -Parameter $PSBoundParameters
            $converted = [notion_databaseproperties]::ConvertFromObject($Properties)
            $request = $converted.ToRequest()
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
        $body = Confirm-NotionDatabaseChange -Cmdlet $PSCmdlet -Kind 'data source' -Id $DataSourceId -Body $body -Property $converted -Request $request -Answer $answer
        if (-not $body)
        {
            return
        }
        # Moving to the trash is already confirmed
        $changes = ($body.Keys.Where({ -not ($_ -eq 'in_trash' -and $InTrash) }) | Sort-Object) -join ', '
        if ($changes -and -not $PSCmdlet.ShouldProcess("Data source $DataSourceId", "Change $changes"))
        {
            return
        }
        if ($body.properties -and -not (Resolve-NotionRelationTarget -Request $body.properties -Cmdlet $PSCmdlet))
        {
            return
        }
        $response = Invoke-NotionApiCall -Uri "/data_sources/$DataSourceId" -Method PATCH -Body $body -APIVersion $script:NotionDataSourceVersion
        if ($null -ne $response)
        {
            $result = [notion_data_source]::ConvertFromObject($response) | Register-NotionReadRelation
            Write-NotionGroupWarning -Property $converted -Database $result
            $result
        }
    }
}
