class notion_filter
# https://developers.notion.com/reference/post-database-query-filter
{
    # Base of all filters. On its own it carries a filter the module has no class for, unchanged.
    hidden [System.Object] $raw

    notion_filter()
    {
    }

    notion_filter([System.Object] $raw)
    {
        $this.raw = $raw
    }

    # The filter as the API expects it
    [System.Object] ToRequest()
    {
        return $this.raw
    }

    static [notion_filter] ConvertFromObject([System.Object] $Value)
    {
        if ($Value -is [notion_filter])
        {
            return $Value
        }
        if ($Value -is [System.Collections.IDictionary])
        {
            $fields = $Value
        }
        elseif ($Value -is [System.Management.Automation.PSCustomObject])
        {
            $fields = [ordered]@{}
            foreach ($field in $Value.PSObject.Properties)
            {
                $fields[$field.Name] = $field.Value
            }
        }
        else
        {
            throw [System.ArgumentException]::new("A filter must be created with New-NotionFilter or be a hashtable in the format of the Notion API.")
        }

        foreach ($combination in @("and", "or"))
        {
            if ($fields.Contains($combination))
            {
                return [notion_compound_filter]::new($combination, $fields[$combination])
            }
        }
        $filter = [notion_property_filter]::TryConvert($fields)
        if ($filter)
        {
            return $filter
        }
        return [notion_filter]::new($Value)
    }
}
