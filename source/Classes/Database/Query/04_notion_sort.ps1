class notion_sort
# https://developers.notion.com/reference/post-database-query-sort
{
    [string] $property
    [string] $timestamp
    [string] $direction = "ascending"

    notion_sort()
    {
    }

    notion_sort([string] $property)
    {
        $this.property = $property
    }

    notion_sort([string] $property, [string] $timestamp, [string] $direction)
    {
        if ([bool]$property -eq [bool]$timestamp)
        {
            throw [System.ArgumentException]::new("A sort needs either a property or a timestamp.")
        }
        if ($timestamp -and ($timestamp -notin @("created_time", "last_edited_time")))
        {
            throw [System.ArgumentException]::new("The timestamp must be created_time or last_edited_time, not '$timestamp'.")
        }
        if ($direction -notin @("ascending", "descending"))
        {
            throw [System.ArgumentException]::new("The direction must be ascending or descending, not '$direction'.")
        }
        $this.property = $property
        $this.timestamp = $timestamp.ToLowerInvariant()
        $this.direction = $direction.ToLowerInvariant()
    }

    # The sort as the API expects it
    [System.Object] ToRequest()
    {
        if ($this.timestamp)
        {
            return [ordered]@{ timestamp = $this.timestamp; direction = $this.direction }
        }
        return [ordered]@{ property = $this.property; direction = $this.direction }
    }

    # A sort, the name of a property, or a hashtable in the format of the API
    static [notion_sort] ConvertFromObject([System.Object] $Value)
    {
        if ($Value -is [notion_sort])
        {
            return $Value
        }
        if ($Value -is [string])
        {
            return [notion_sort]::new($Value)
        }
        return [notion_sort]::new($Value.property, $Value.timestamp, ($Value.direction ?? "ascending"))
    }
}
