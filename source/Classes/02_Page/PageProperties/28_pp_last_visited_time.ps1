class notion_last_visited_time_page_property : PagePropertiesBase
# Read only. The value is not documented, a timestamp is expected.
{
    # $null when there is no visit
    [object] $last_visited_time

    notion_last_visited_time_page_property($value) : base("last_visited_time")
    {
        if ($value)
        {
            $this.last_visited_time = ConvertTo-NotionFormattedDateTime -InputDate $value -fieldName "last_visited_time"
        }
    }

    [bool] IsReadOnly()
    {
        return $true
    }

    static [notion_last_visited_time_page_property] ConvertFromObject($Value)
    {
        return [notion_last_visited_time_page_property]::new($Value.last_visited_time)
    }
}
