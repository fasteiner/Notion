function Update-NotionView
{
    <#
    .SYNOPSIS
        Changes a view of a database.

    .DESCRIPTION
        Changes the name, filter, sort orders, quick filters or layout of a view. Only what is given is changed.
        The entries of the database are not touched. The type of a view cannot be changed.

        If one of the values cannot be used, the function writes an error and changes nothing.

    .PARAMETER ViewId
        The id of the view to change. Ids and views can be piped in.

    .PARAMETER Name
        The new name of the view.

    .PARAMETER Filter
        The new filter: created with New-NotionFilter, or a hashtable in the format of the Notion API.
        $null removes the filter, the view then shows all entries. An empty filter such as @{} is refused.
        A command that fails or finds nothing also gives $null: read the value first with -ErrorAction Stop and check it.
        The filter of a view that was not found is $null as well, without a further error.

    .PARAMETER Sort
        The new sort orders: created with New-NotionSort, the name of a property (ascending), or a hashtable in the
        format of the Notion API. They replace the existing ones. $null removes them. A view cannot be sorted by a
        timestamp, only by a property of the type created_time or last_edited_time.
        A command that fails or finds nothing also gives $null: read the value first with -ErrorAction Stop and check it.

    .PARAMETER QuickFilter
        The filters shown above the view as a hashtable: the name of the property and a filter for it, created with
        New-NotionFilter or a condition in the format of the Notion API. Quick filters that are not named stay as they
        are, a name with the value $null is removed. $null instead of the hashtable removes all,
        an empty hashtable is refused.
        A command that fails or finds nothing also gives $null: read the value first with -ErrorAction Stop and check it.

    .PARAMETER Configuration
        The new layout as a hashtable in the format of the Notion API. It needs the key "type" with the type of the view.

    .INPUTS
        [string], [notion_view]

    .OUTPUTS
        [notion_view]
        The changed view. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        $filter = New-NotionFilter -Property "Due" -Type date -Operator past_week
        Update-NotionView -ViewId "a3f1b2c4-5678-4def-abcd-1234567890ab" -Name "Last week" -Filter $filter

        Changes the name and the filter of the view.

    .EXAMPLE
        Get-NotionView -ViewId "a3f1b2c4-5678-4def-abcd-1234567890ab" | Update-NotionView -Sort $null -WhatIf

        Shows what would happen if the sort orders of the view were removed.

    .LINK
        https://developers.notion.com/reference/update-a-view
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "Medium")]
    [OutputType([notion_view])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the view to change")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$ViewId,

        [Parameter(HelpMessage = "The new name of the view")]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(HelpMessage = "The new filter, null removes it")]
        [AllowNull()]
        [object]$Filter,

        [Parameter(HelpMessage = "The new sort orders, null removes them")]
        [AllowNull()]
        [AllowEmptyCollection()]
        [object[]]$Sort,

        [Parameter(HelpMessage = "The quick filters to add, change or remove")]
        [AllowNull()]
        [object]$QuickFilter,

        [Parameter(HelpMessage = "The new layout in the format of the Notion API")]
        [ValidateNotNull()]
        [object]$Configuration
    )

    process
    {
        try
        {
            $body = ConvertTo-NotionViewRequest -Parameter $PSBoundParameters
            if ($Name)
            {
                $body.name = $Name
            }
            if ($body.Count -eq 0)
            {
                throw [System.ArgumentException]::new("There is nothing to change.")
            }
        }
        catch
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The view $ViewId was not changed. $($_.Exception.Message)", $_.Exception),
                    "InvalidView", [System.Management.Automation.ErrorCategory]::InvalidArgument, $ViewId))
            return
        }
        if (-not $PSCmdlet.ShouldProcess("View $ViewId", "Change $(($body.Keys | Sort-Object) -join ', ')"))
        {
            return
        }
        $response = Invoke-NotionApiCall -Uri "/views/$ViewId" -Method PATCH -Body $body -APIVersion $script:NotionDataSourceVersion
        if ($null -ne $response)
        {
            [notion_view]::ConvertFromObject($response)
        }
    }
}
