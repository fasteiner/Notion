function Get-NotionViewEntry
{
    <#
    .SYNOPSIS
        Gets the entries of a view, as Notion shows them there.

    .DESCRIPTION
        Returns the pages of a view, with its filter and in its order.

        Notion answers only with the ids of the pages. Each page is read with a request of its own and returned right
        away, so 100 entries take more than 100 requests. Use -First to get fewer. Get-NotionDatabaseEntry needs one
        request for 100 entries, but does not know the view.

    .PARAMETER ViewId
        The id of the view. Ids and views can be piped in.

    .PARAMETER First
        Returns only this many entries.

    .INPUTS
        [string], [notion_view]

    .OUTPUTS
        [notion_page]

    .EXAMPLE
        Get-NotionViewEntry -ViewId "a3f1b2c4-5678-4def-abcd-1234567890ab" -First 10

        Gets the first ten entries of the view.

    .EXAMPLE
        Get-NotionView -DatabaseId $databaseId | Where-Object name -eq "Open" | Get-NotionViewEntry

        Gets the entries of the view "Open".

    .LINK
        https://developers.notion.com/reference/create-view-query

    .LINK
        https://developers.notion.com/reference/get-view-query-results
    #>
    [CmdletBinding()]
    [OutputType([notion_page])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the view")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$ViewId,

        [Parameter(HelpMessage = "The number of entries to return")]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$First
    )

    process
    {
        $version = @{ APIVersion = $script:NotionDataSourceVersion }
        # Notion runs the view once and keeps the result for 15 minutes. This answer has the first ids and is no list,
        # so what Invoke-NotionApiCall does for a list is done here. The rest of the ids is a normal list.
        $pageSize = $First ? [Math]::Min($First, 100) : 100
        $query = Invoke-NotionApiCall -Uri "/views/$ViewId/queries" -Method POST -Body @{ page_size = $pageSize } @version
        if ($null -eq $query)
        {
            return
        }
        $address = "/views/$ViewId/queries/$($query.id)"
        try
        {
            $ids = @($query.results).Where({ $_ }).ForEach({ $_.id })
            $count = 0
            $isRest = $false
            while ($true)
            {
                foreach ($id in $ids)
                {
                    $count++
                    $page = Invoke-NotionApiCall -Uri "/pages/$id" -Method GET @version
                    if ($null -ne $page)
                    {
                        [notion_page]::ConvertFromObject($page)
                    }
                }
                if ($isRest -or -not $query.has_more -or ($First -and $count -ge $First))
                {
                    break
                }
                $limit = $First ? @{ First = $First - $count } : @{}
                $ids = @(Invoke-NotionApiCall -Uri $address -Method GET -QueryParameter @{ start_cursor = $query.next_cursor } @version @limit).ForEach({ $_.id })
                $isRest = $true
            }
            if ($query.request_status.type -eq "incomplete" -and -not $isRest -and -not ($First -and $count -ge $First))
            {
                Write-Warning "Notion did not return the whole view ($($query.request_status.incomplete_reason)). Narrow it down with a filter."
            }
        }
        finally
        {
            # Only tidies up, the result is there already
            $null = Invoke-NotionApiCall -Uri $address -Method DELETE @version -ErrorAction Ignore
        }
    }
}
