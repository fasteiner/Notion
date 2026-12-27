function Get-NotionDatabaseEntry
{
    <#
    .SYNOPSIS
        Gets the entries of a Notion database, filtered and sorted.

    .DESCRIPTION
        Queries a database and returns its entries. Without a filter all entries are returned that are not in the trash.
        A wiki database can also contain databases.

    .PARAMETER DatabaseId
        The id of the database to query. Takes ids and the output of Get-NotionDatabase from the pipeline.

    .PARAMETER Filter
        A filter created with New-NotionFilter, or a hashtable in the format of the Notion API.
        An empty filter, such as $null, is refused: it would return all entries.

    .PARAMETER Sort
        One or more sort orders, the first one takes precedence: created with New-NotionSort,
        the name of a property (ascending), or a hashtable in the format of the Notion API.

    .PARAMETER Property
        The names or ids of the properties to return. Without it all properties are returned.

    .PARAMETER First
        Returns only this many entries.

    .OUTPUTS
        notion_page
        notion_database

    .EXAMPLE
        Get-NotionDatabaseEntry -DatabaseId "1a2b3c4d5e6f47a8b9c0d1e2f3a4b5c6"

        Gets all entries of the database.

    .EXAMPLE
        $filter = New-NotionFilter -Property "Done" -Type checkbox -Operator equals -Value $false
        $sort = New-NotionSort -Property "Due" -Descending
        Get-NotionDatabaseEntry -DatabaseId "1a2b3c4d5e6f47a8b9c0d1e2f3a4b5c6" -Filter $filter -Sort $sort -First 10

        Gets the ten open entries with the latest due date.

    .EXAMPLE
        Get-NotionDatabase "1a2b3c4d5e6f47a8b9c0d1e2f3a4b5c6" | Get-NotionDatabaseEntry -Sort "Name"

        Gets all entries sorted by name.

    .LINK
        https://developers.notion.com/reference/post-database-query
    #>
    [CmdletBinding()]
    [OutputType([notion_page], [notion_database])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the database")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string] $DatabaseId,

        [Parameter(HelpMessage = "The filter the entries must match")]
        [ValidateNotNull()]
        [System.Object] $Filter,

        [Parameter(HelpMessage = "The sort orders")]
        [System.Object[]] $Sort,

        [Parameter(HelpMessage = "The names or ids of the properties to return")]
        [string[]] $Property,

        [Parameter(HelpMessage = "The number of entries to return")]
        [ValidateRange(1, [int]::MaxValue)]
        [int] $First
    )

    process
    {
        $body = @{}
        if ($PSBoundParameters.ContainsKey("Filter"))
        {
            $body["filter"] = [notion_filter]::ConvertFromObject($Filter).ToRequest()
        }
        if ($Sort)
        {
            $body["sorts"] = @($Sort.ForEach({ [notion_sort]::ConvertFromObject($_).ToRequest() }))
        }

        $uri = "/databases/$DatabaseId/query"
        if ($Property)
        {
            $uri += "?" + ($Property.ForEach({ "filter_properties=" + [uri]::EscapeDataString($_) }) -join "&")
        }

        $paging = @{}
        if ($First)
        {
            $paging["first"] = $First
        }
        $response = Invoke-NotionApiCall -method POST -uri $uri -body $body @paging
        if ($response)
        {
            $response | ConvertTo-NotionObject
        }
    }
}
