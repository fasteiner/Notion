function Search-Notion
{
    <#
    .SYNOPSIS
        Searches pages and databases by title.

    .DESCRIPTION
        Searches the titles of all pages and databases that are shared with the integration. Without a query all of them are returned.
        Notion updates its search index with a delay, and the search is no complete list of all content.
        To find entries of one database use Get-NotionDatabaseEntry.

    .PARAMETER Query
        The text to look for in the titles. An empty text is refused, because it would return everything.

    .PARAMETER Type
        Returns only pages or only databases. The default is All.

    .PARAMETER SortDirection
        Sorts by the time of the last edit. Without it Notion sorts by relevance.

    .PARAMETER First
        Returns only this many results.

    .OUTPUTS
        notion_page
        notion_database

    .EXAMPLE
        Search-Notion "Meeting notes"

        Finds pages and databases with "Meeting notes" in the title.

    .EXAMPLE
        Search-Notion -Type Page -SortDirection descending -First 5

        Gets the five pages edited last.

    .LINK
        https://developers.notion.com/reference/post-search
    #>
    [CmdletBinding()]
    [OutputType([notion_page], [notion_database])]
    param (
        [Parameter(Position = 0, ValueFromPipeline = $true, HelpMessage = "The text to look for in the titles")]
        [Alias("Title")]
        [ValidatePattern("\S", ErrorMessage = "The text to look for is empty. Leave out -Query to get everything.")]
        [string] $Query,

        [Parameter(HelpMessage = "Which objects to return")]
        [Alias("Filter")]
        [ValidateSet("All", "Page", "Database")]
        [string] $Type = "All",

        [Parameter(HelpMessage = "Sort by the time of the last edit")]
        [ValidateSet("ascending", "descending")]
        [string] $SortDirection,

        [Parameter(HelpMessage = "The number of results to return")]
        [ValidateRange(1, [int]::MaxValue)]
        [int] $First
    )

    process
    {
        $body = @{}
        if ($Query)
        {
            $body["query"] = $Query
        }
        if ($Type -ne "All")
        {
            $body["filter"] = @{ property = "object"; value = $Type.ToLowerInvariant() }
        }
        if ($SortDirection)
        {
            $body["sort"] = [notion_sort]::new("", "last_edited_time", $SortDirection).ToRequest()
        }

        $paging = @{}
        if ($First)
        {
            $paging["first"] = $First
        }
        $response = Invoke-NotionApiCall -method POST -uri "/search" -body $body @paging
        if ($response)
        {
            $response | ConvertTo-NotionObject | Register-NotionReadRelation
        }
    }
}
