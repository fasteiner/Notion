class notion_view
# https://developers.notion.com/reference/view
{
    [string] $object = "view"
    [string] $id
    [notion_parent] $parent
    # Empty for a dashboard, whose widgets have a data source each
    [string] $data_source_id
    [string] $name
    # table, board, list, calendar, timeline, gallery, form, chart, map, dashboard, custom ...
    [string] $type
    # The next four as Notion sends them: a view has to stay readable, whatever Notion adds
    [object] $filter
    [object[]] $sorts
    [object] $quick_filters
    [object] $configuration
    # Only for the type custom
    [object] $custom_view
    # Only for a widget: the dashboard it belongs to
    [string] $dashboard_view_id
    [string] $created_time
    [notion_user] $created_by
    [string] $last_edited_time
    [notion_user] $last_edited_by
    [string] $url

    notion_view()
    {
    }

    static [notion_view] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_view])
        {
            return $Value
        }
        $view = [notion_view]::new()
        foreach ($field in "id", "data_source_id", "name", "type", "dashboard_view_id", "url")
        {
            $view.$field = $Value.$field ?? [NullString]::Value
        }
        foreach ($field in "filter", "sorts", "quick_filters", "configuration", "custom_view")
        {
            $view.$field = $Value.$field
        }
        if ($Value.parent)
        {
            $view.parent = [notion_parent]::ConvertFromObject($Value.parent)
        }
        foreach ($field in "created_time", "last_edited_time")
        {
            if ($Value.$field)
            {
                $view.$field = ConvertTo-NotionFormattedDateTime -InputDate $Value.$field -fieldName $field
            }
        }
        foreach ($field in "created_by", "last_edited_by")
        {
            if ($Value.$field)
            {
                $view.$field = [notion_user]::ConvertFromObject($Value.$field)
            }
        }
        return $view
    }
}
