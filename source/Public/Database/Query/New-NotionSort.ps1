function New-NotionSort
{
    <#
    .SYNOPSIS
        Creates a sort order for the entries of a Notion database.

    .DESCRIPTION
        Creates a sort order by a property or by a timestamp. It is used with Get-NotionDatabaseEntry.
        Nothing is sent to Notion.

    .PARAMETER Property
        The name of the database property.

    .PARAMETER Timestamp
        Sorts by the time an entry was created or last edited, without a property.

    .PARAMETER Descending
        Sorts in descending order. The default is ascending.

    .OUTPUTS
        notion_sort

    .EXAMPLE
        New-NotionSort -Property "Name"

        Sorts by the property "Name" in ascending order.

    .EXAMPLE
        New-NotionSort -Timestamp last_edited_time -Descending

        Entries edited last come first.

    .LINK
        https://developers.notion.com/reference/post-database-query-sort
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an object in memory only')]
    [CmdletBinding(DefaultParameterSetName = "Property")]
    [OutputType([notion_sort])]
    param (
        [Parameter(ParameterSetName = "Property", Mandatory = $true, Position = 0, ValueFromPipeline = $true, HelpMessage = "The name of the property")]
        [ValidateNotNullOrEmpty()]
        [string] $Property,

        [Parameter(ParameterSetName = "Timestamp", Mandatory = $true, HelpMessage = "The timestamp to sort by")]
        [ValidateSet("created_time", "last_edited_time")]
        [string] $Timestamp,

        [Parameter(HelpMessage = "Sort in descending order")]
        [switch] $Descending
    )

    process
    {
        [notion_sort]::new($Property, $Timestamp, ($Descending ? "descending" : "ascending"))
    }
}
