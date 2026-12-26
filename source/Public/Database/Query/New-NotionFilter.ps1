function New-NotionFilter
{
    <#
    .SYNOPSIS
        Creates a filter for the entries of a Notion database.

    .DESCRIPTION
        Creates a condition on a property or on a timestamp, or combines several filters with "and" / "or".
        The filter is used with Get-NotionDatabaseEntry. Nothing is sent to Notion.

    .PARAMETER Property
        The name or the id of the database property.

    .PARAMETER Type
        The type of the database property.

    .PARAMETER Timestamp
        Filters by the time an entry was created or last edited, without a property.

    .PARAMETER Operator
        How the property is compared. Which operators exist depends on the type; a wrong one is answered with the possible ones.

    .PARAMETER Value
        The value to compare with. Not needed for is_empty, is_not_empty and periods such as past_week.
        - date: a [datetime], an ISO 8601 date or a relative date of Notion such as "today" or "one_week_ago".
          A [datetime] at midnight is sent as a day for a date property, and with the local offset for a timestamp.
          A time without an offset is the local time, also as text.
        - select, status, multi_select: one name or several, any of which matches
        - people, relation: an id or an object with an id (a user, a page)

    .PARAMETER ResultType
        For a formula: the type of its result (checkbox, date, number, string).
        For a rollup: date or number, or with -Aggregation the type of the rolled up property
        (rich_text for a title, too).

    .PARAMETER Aggregation
        For a rollup that shows the original values: any, every or none of them must match.

    .PARAMETER And
        The filters that must all match.

    .PARAMETER Or
        The filters of which at least one must match.

    .OUTPUTS
        notion_property_filter
        notion_compound_filter

    .EXAMPLE
        New-NotionFilter -Property "Done" -Type checkbox -Operator equals -Value $false

        Entries that are not done.

    .EXAMPLE
        $open = New-NotionFilter -Property "Status" -Type status -Operator does_not_equal -Value "Done"
        $urgent = New-NotionFilter -Property "Due" -Type date -Operator on_or_before -Value "tomorrow"
        New-NotionFilter -And $open, $urgent

        Entries that are open and due by tomorrow.

    .EXAMPLE
        New-NotionFilter -Timestamp last_edited_time -Operator past_week

        Entries edited within the past week.

    .EXAMPLE
        New-NotionFilter -Property "Related tasks" -Type rollup -Aggregation any -ResultType rich_text -Operator contains -Value "Migration"

        Entries with at least one related task whose rolled up text contains "Migration".

    .LINK
        https://developers.notion.com/reference/post-database-query-filter
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an object in memory only')]
    [CmdletBinding(DefaultParameterSetName = "Property")]
    [OutputType([notion_property_filter], [notion_compound_filter])]
    param (
        [Parameter(ParameterSetName = "Property", Mandatory = $true, Position = 0, HelpMessage = "The name or the id of the property")]
        [ValidateNotNullOrEmpty()]
        [string] $Property,

        [Parameter(ParameterSetName = "Property", Mandatory = $true, Position = 1, HelpMessage = "The type of the property")]
        [ValidateSet("checkbox", "created_by", "created_time", "date", "email", "files", "formula", "last_edited_by", "last_edited_time",
            "multi_select", "number", "people", "phone_number", "relation", "rich_text", "rollup", "select", "status", "title", "unique_id", "url", "verification")]
        [string] $Type,

        [Parameter(ParameterSetName = "Timestamp", Mandatory = $true, HelpMessage = "The timestamp to filter by")]
        [ValidateSet("created_time", "last_edited_time")]
        [string] $Timestamp,

        [Parameter(ParameterSetName = "Property", Mandatory = $true, Position = 2, HelpMessage = "How to compare")]
        [Parameter(ParameterSetName = "Timestamp", Mandatory = $true, HelpMessage = "How to compare")]
        [ValidateSet("equals", "does_not_equal", "contains", "does_not_contain", "starts_with", "ends_with",
            "greater_than", "less_than", "greater_than_or_equal_to", "less_than_or_equal_to",
            "before", "after", "on_or_before", "on_or_after", "is_empty", "is_not_empty",
            "past_week", "past_month", "past_year", "this_week", "next_week", "next_month", "next_year", "status")]
        [string] $Operator,

        [Parameter(ParameterSetName = "Property", Position = 3, HelpMessage = "The value to compare with")]
        [Parameter(ParameterSetName = "Timestamp", HelpMessage = "The value to compare with")]
        [System.Object] $Value,

        [Parameter(ParameterSetName = "Property", HelpMessage = "The type of the result of a formula or a rollup")]
        [ValidateSet("string", "checkbox", "date", "files", "multi_select", "number", "people", "relation", "rich_text", "select", "status")]
        [string] $ResultType,

        [Parameter(ParameterSetName = "Property", HelpMessage = "Which values of a rollup must match")]
        [ValidateSet("any", "every", "none")]
        [string] $Aggregation,

        [Parameter(ParameterSetName = "And", Mandatory = $true, HelpMessage = "The filters that must all match")]
        [ValidateNotNullOrEmpty()]
        [System.Object[]] $And,

        [Parameter(ParameterSetName = "Or", Mandatory = $true, HelpMessage = "The filters of which at least one must match")]
        [ValidateNotNullOrEmpty()]
        [System.Object[]] $Or
    )

    switch ($PSCmdlet.ParameterSetName)
    {
        "And"
        {
            [notion_compound_filter]::new("and", $And)
        }
        "Or"
        {
            [notion_compound_filter]::new("or", $Or)
        }
        "Timestamp"
        {
            [notion_property_filter]::ForTimestamp($Timestamp, $Operator, $Value)
        }
        default
        {
            [notion_property_filter]::new($Property, $Type, $Aggregation, $ResultType, $Operator, $Value)
        }
    }
}
