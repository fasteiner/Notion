class notion_compound_filter : notion_filter
# Several filters, all (and) or at least one (or) of which must match
# https://developers.notion.com/reference/post-database-query-filter#compound-filter-conditions
{
    [string] $operator
    [notion_filter[]] $filters = @()

    notion_compound_filter()
    {
    }

    notion_compound_filter([string] $operator, [System.Object[]] $filters)
    {
        if ($operator -notin @("and", "or"))
        {
            throw [System.ArgumentException]::new("Filters are combined with and / or, not with '$operator'.")
        }
        if ($filters.Count -eq 0)
        {
            throw [System.ArgumentException]::new("There is no filter to combine.")
        }
        $this.operator = $operator.ToLowerInvariant()
        $this.filters = @($filters.ForEach({ [notion_filter]::ConvertFromObject($_) }))
    }

    [System.Object] ToRequest()
    {
        return [ordered]@{ $this.operator = @($this.filters.ForEach({ $_.ToRequest() })) }
    }
}
