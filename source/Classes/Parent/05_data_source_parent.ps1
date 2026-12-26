class notion_data_source_parent : notion_parent
# https://developers.notion.com/reference/parent-object#data-source-parent
{
    [string] $data_source_id
    # The database of the data source, where Notion returns it. It is not sent.
    [string] $database_id

    notion_data_source_parent() : base("data_source_id")
    {
    }

    notion_data_source_parent([string]$data_source_id) : base("data_source_id")
    {
        $this.data_source_id = $data_source_id
    }

    # The parent as the API takes it
    [hashtable] ToRequest()
    {
        return @{ type = "data_source_id"; data_source_id = $this.data_source_id }
    }

    static [notion_data_source_parent] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_data_source_parent])
        {
            return $Value
        }
        $data_source_parent = [notion_data_source_parent]::new($Value.data_source_id)
        $data_source_parent.database_id = $Value.database_id ?? [NullString]::Value
        return $data_source_parent
    }
}
