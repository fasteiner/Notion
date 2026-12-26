class notion_property_filter : notion_filter
# One condition on a property or on a timestamp of an entry
# https://developers.notion.com/reference/post-database-query-filter#the-filter-object
{
    [string] $property
    [string] $timestamp
    [string] $type
    # For a rollup of several values: any, every or none of them must match
    [string] $aggregation
    # For a formula or a rollup: the type of the result
    [string] $result_type
    [string] $operator
    [System.Object] $value

    hidden static [string[]] $text_operators = @("equals", "does_not_equal", "contains", "does_not_contain", "starts_with", "ends_with", "is_empty", "is_not_empty")
    hidden static [string[]] $number_operators = @("equals", "does_not_equal", "greater_than", "less_than", "greater_than_or_equal_to", "less_than_or_equal_to", "is_empty", "is_not_empty")
    hidden static [string[]] $date_operators = @("equals", "before", "after", "on_or_before", "on_or_after", "is_empty", "is_not_empty", "past_week", "past_month", "past_year", "this_week", "next_week", "next_month", "next_year")
    hidden static [string[]] $option_operators = @("equals", "does_not_equal", "is_empty", "is_not_empty")
    hidden static [string[]] $list_operators = @("contains", "does_not_contain", "is_empty", "is_not_empty")

    hidden static [hashtable] $operators = @{
        checkbox         = @("equals", "does_not_equal")
        created_by       = [notion_property_filter]::list_operators
        created_time     = [notion_property_filter]::date_operators
        date             = [notion_property_filter]::date_operators
        email            = [notion_property_filter]::text_operators
        files            = @("is_empty", "is_not_empty")
        last_edited_by   = [notion_property_filter]::list_operators
        last_edited_time = [notion_property_filter]::date_operators
        multi_select     = [notion_property_filter]::list_operators
        number           = [notion_property_filter]::number_operators
        people           = [notion_property_filter]::list_operators
        phone_number     = [notion_property_filter]::text_operators
        relation         = [notion_property_filter]::list_operators
        rich_text        = [notion_property_filter]::text_operators
        select           = [notion_property_filter]::option_operators
        status           = [notion_property_filter]::option_operators
        title            = [notion_property_filter]::text_operators
        unique_id        = @("equals", "does_not_equal", "greater_than", "less_than", "greater_than_or_equal_to", "less_than_or_equal_to")
        url              = [notion_property_filter]::text_operators
        verification     = @("status", "does_not_equal")
        # The result of a formula that is a text
        string           = [notion_property_filter]::text_operators
    }

    hidden static [string[]] $formula_results = @("checkbox", "date", "number", "string")
    # Notion refuses all other types below any, every and none
    hidden static [string[]] $rollup_types = @("checkbox", "date", "files", "multi_select", "number", "people", "relation", "rich_text", "select", "status")

    notion_property_filter()
    {
    }

    # Condition on a property
    notion_property_filter([string] $property, [string] $type, [string] $operator, [System.Object] $value)
    {
        $this.property = $property
        $this.type = $type
        $this.operator = $operator
        $this.value = $value
        $this.Complete()
    }

    # Condition on the result of a formula or a rollup
    notion_property_filter([string] $property, [string] $type, [string] $aggregation, [string] $result_type, [string] $operator, [System.Object] $value)
    {
        $this.property = $property
        $this.type = $type
        $this.aggregation = $aggregation
        $this.result_type = $result_type
        $this.operator = $operator
        $this.value = $value
        $this.Complete()
    }

    # Condition on created_time or last_edited_time of the entry itself
    static [notion_property_filter] ForTimestamp([string] $timestamp, [string] $operator, [System.Object] $value)
    {
        if ($timestamp -notin @("created_time", "last_edited_time"))
        {
            throw [System.ArgumentException]::new("The timestamp must be created_time or last_edited_time, not '$timestamp'.")
        }
        $filter = [notion_property_filter]::new()
        $filter.timestamp = $timestamp.ToLowerInvariant()
        $filter.type = $filter.timestamp
        $filter.operator = $operator
        $filter.value = $value
        $filter.Complete()
        return $filter
    }

    # Checks the condition and brings its value into the format of the API
    hidden [void] Complete()
    {
        $this.type = $this.type.ToLowerInvariant()
        $this.operator = $this.operator.ToLowerInvariant()
        $this.aggregation = "$($this.aggregation)".ToLowerInvariant()
        $this.result_type = "$($this.result_type)".ToLowerInvariant()
        $compared = $this.type

        if ($this.type -eq "formula")
        {
            if ($this.result_type -notin [notion_property_filter]::formula_results)
            {
                throw [System.ArgumentException]::new("A formula filter needs the type of the result: $([notion_property_filter]::formula_results -join ', ').")
            }
            if ($this.aggregation)
            {
                throw [System.ArgumentException]::new("Only a rollup filter has an aggregation.")
            }
            $compared = $this.result_type
        }
        elseif ($this.type -eq "rollup")
        {
            if ($this.aggregation)
            {
                if ($this.aggregation -notin @("any", "every", "none"))
                {
                    throw [System.ArgumentException]::new("The aggregation of a rollup must be any, every or none, not '$($this.aggregation)'.")
                }
                if ($this.result_type -notin [notion_property_filter]::rollup_types)
                {
                    throw [System.ArgumentException]::new("A rollup filter with '$($this.aggregation)' needs the type of the rolled up property: $([notion_property_filter]::rollup_types -join ', '). Use rich_text for a title.")
                }
            }
            elseif ($this.result_type -notin @("date", "number"))
            {
                throw [System.ArgumentException]::new("A rollup filter needs the type of the result (date or number), or an aggregation (any, every or none) and the type of the rolled up property.")
            }
            $compared = $this.result_type
        }
        elseif ($this.aggregation -or $this.result_type)
        {
            throw [System.ArgumentException]::new("Only formula and rollup filters have a result type, '$($this.type)' has none.")
        }

        $allowed = [notion_property_filter]::operators[$compared]
        if (-not $allowed)
        {
            throw [System.ArgumentException]::new("There is no filter for the type '$compared'.")
        }
        if ($this.operator -notin $allowed)
        {
            throw [System.ArgumentException]::new("The operator '$($this.operator)' does not exist for '$compared'. Possible: $($allowed -join ', ').")
        }
        $this.value = [notion_property_filter]::ConvertValue($compared, $this.operator, $this.value)
    }

    # Operators that compare with nothing
    static [bool] NeedsValue([string] $operator)
    {
        return $operator -notmatch '^(is_empty|is_not_empty|this_week|(past|next)_(week|month|year))$'
    }

    hidden static [System.Object] ConvertValue([string] $type, [string] $operator, [System.Object] $value)
    {
        if (-not [notion_property_filter]::NeedsValue($operator))
        {
            if ($operator -in @("is_empty", "is_not_empty"))
            {
                if (($null -ne $value) -and -not (($value -is [bool]) -and $value))
                {
                    throw [System.ArgumentException]::new("'$operator' can only be `$true. Use is_empty or is_not_empty for the opposite.")
                }
                return $true
            }
            $isEmptyObject = (($value -is [System.Collections.IDictionary]) -and ($value.Count -eq 0)) -or
            (($value -is [System.Management.Automation.PSCustomObject]) -and (@($value.PSObject.Properties).Count -eq 0))
            if (($null -ne $value) -and -not $isEmptyObject)
            {
                throw [System.ArgumentException]::new("The operator '$operator' takes no value.")
            }
            return @{}
        }
        if ($null -eq $value)
        {
            throw [System.ArgumentException]::new("The operator '$operator' needs a value. Use is_empty or is_not_empty to look for empty properties.")
        }
        $single = $value
        if (($value -is [array]) -and ($type -notin @("select", "status", "multi_select")))
        {
            if ($value.Count -ne 1)
            {
                throw [System.ArgumentException]::new("The operator '$operator' takes one value for '$type'. Combine several filters with New-NotionFilter -Or.")
            }
            $single = $value[0]
        }
        if ($type -eq "checkbox")
        {
            if ($single -isnot [bool])
            {
                throw [System.ArgumentException]::new("A checkbox is compared with `$true or `$false, not with '$single'.")
            }
            return $single
        }
        if ($type -in @("number", "unique_id"))
        {
            if ($single -is [string])
            {
                $number = 0.0
                if (-not [double]::TryParse($single, [System.Globalization.NumberStyles]::Float, [cultureinfo]::InvariantCulture, [ref]$number))
                {
                    throw [System.ArgumentException]::new("'$single' is not a number. Use a point for decimals.")
                }
                return $number
            }
            if (($single -is [bool]) -or ($null -eq ($single -as [double])))
            {
                throw [System.ArgumentException]::new("'$single' is not a number.")
            }
            return $single
        }
        if ($type -in @("date", "created_time", "last_edited_time"))
        {
            return [notion_property_filter]::ConvertDate($single, ($type -eq "date"))
        }
        if ($type -in @("people", "created_by", "last_edited_by", "relation"))
        {
            # An id, or an object that has one: a user, a page
            return [notion_property_filter]::GetText($single, "id")
        }
        if ($type -in @("select", "status", "multi_select"))
        {
            # One name or several
            $names = @($single).ForEach({ [notion_property_filter]::GetText($_, "name") })
            return ($names.Count -eq 1) ? $names[0] : [string[]]$names
        }
        return [notion_property_filter]::GetText($single, "")
    }

    # The text of a simple value, or the given field of an object. Any other object would become the name of its class.
    hidden static [string] GetText([System.Object] $value, [string] $field)
    {
        if ($field -and $value.$field)
        {
            return [string]$value.$field
        }
        $simple = $value -is [string] -or $value -is [valuetype]
        if (-not $simple -and $value.PSObject.BaseObject -isnot [string])
        {
            $reason = $field ? "has no $field" : "is no text"
            throw [System.ArgumentException]::new("The value of the type $($value.GetType().Name) $reason.")
        }
        return [string]$value
    }

    # A date property can hold a day, so a day without a time stays a day there. A timestamp is always
    # a point in time. A local time is sent with its offset, or Notion reads it as UTC.
    hidden static [string] ConvertDate([System.Object] $value, [bool] $allowDay)
    {
        $culture = [cultureinfo]::InvariantCulture
        if ($value -is [datetime])
        {
            if ($allowDay -and ($value.TimeOfDay -eq [timespan]::Zero) -and ($value.Kind -ne [System.DateTimeKind]::Utc))
            {
                return $value.ToString("yyyy-MM-dd", $culture)
            }
            return ([System.DateTimeOffset]$value).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz", $culture)
        }
        if ($value -is [System.DateTimeOffset])
        {
            return $value.ToString("yyyy-MM-ddTHH:mm:ss.fffzzz", $culture)
        }
        $text = [string]$value
        if ($text -in @("today", "tomorrow", "yesterday", "one_week_ago", "one_week_from_now", "one_month_ago", "one_month_from_now"))
        {
            return $text.ToLowerInvariant()
        }
        $parts = [regex]::Match($text, '^\d{4}-\d{2}-\d{2}(?<time>T\d{2}:\d{2}(:\d{2}(\.\d{1,7})?)?(?<offset>Z|[+-]\d{2}:\d{2})?)?$')
        $time = [System.DateTimeOffset]::MinValue
        # Without an offset the text is the local time
        if (-not $parts.Success -or -not [System.DateTimeOffset]::TryParse($text, $culture, [System.Globalization.DateTimeStyles]::AssumeLocal, [ref]$time))
        {
            throw [System.ArgumentException]::new("'$text' is no date. Use a day like 2026-09-15, a time like 2026-09-15T09:00:00+02:00 or a relative date like today.")
        }
        if ($parts.Groups["time"].Success -and -not $parts.Groups["offset"].Success)
        {
            return $time.ToString("yyyy-MM-ddTHH:mm:ss.fffzzz", $culture)
        }
        return $text
    }

    [System.Object] ToRequest()
    {
        $condition = [ordered]@{ $this.operator = $this.value }
        if ($this.result_type)
        {
            $condition = [ordered]@{ $this.result_type = $condition }
        }
        if ($this.aggregation)
        {
            $condition = [ordered]@{ $this.aggregation = $condition }
        }
        $filter = [ordered]@{}
        if ($this.timestamp)
        {
            $filter["timestamp"] = $this.timestamp
        }
        else
        {
            $filter["property"] = $this.property
        }
        # A created_time or last_edited_time property has the same key as the timestamp
        $filter[$this.type] = $condition
        return $filter
    }

    # The class for a filter in the format of the API, or nothing if it has another shape
    static [notion_property_filter] TryConvert([System.Collections.IDictionary] $fields)
    {
        $typeName = @($fields.Keys).Where({ $_ -notin @("property", "timestamp", "type") })
        if (($typeName.Count -ne 1) -or (($typeName[0] -notin @("formula", "rollup")) -and (($typeName[0] -eq "string") -or -not [notion_property_filter]::operators.ContainsKey($typeName[0]))))
        {
            return $null
        }
        $path = @()
        $entry = $null
        $condition = $fields[$typeName[0]]
        $levels = switch ($typeName[0])
        {
            "formula" { 1 }
            "rollup" { 2 }
            default { 0 }
        }
        while ($true)
        {
            $entry = [notion_property_filter]::SingleEntry($condition)
            if ($null -eq $entry)
            {
                return $null
            }
            if (($path.Count -ge $levels) -or (($path.Count -eq 1) -and ($path[0] -in @("date", "number"))))
            {
                break
            }
            $path += $entry.Name
            $condition = $entry.Value
        }
        if (-not $fields["timestamp"] -and -not $fields["property"])
        {
            throw [System.ArgumentException]::new("A filter needs the name or id of a property, or a timestamp.")
        }
        if ($fields.Contains("timestamp"))
        {
            return [notion_property_filter]::ForTimestamp($fields["timestamp"], $entry.Name, $entry.Value)
        }
        $aggregationName = ($path.Count -eq 2) ? $path[0] : ""
        $resultName = ($path.Count -gt 0) ? $path[-1] : ""
        return [notion_property_filter]::new($fields["property"], $typeName[0], $aggregationName, $resultName, $entry.Name, $entry.Value)
    }

    hidden static [System.Object] SingleEntry([System.Object] $value)
    {
        if ($value -is [System.Collections.IDictionary])
        {
            $entries = @($value.GetEnumerator().ForEach({ [pscustomobject]@{ Name = $_.Key; Value = $_.Value } }))
        }
        else
        {
            $entries = @($value.PSObject.Properties.ForEach({ [pscustomobject]@{ Name = $_.Name; Value = $_.Value } }))
        }
        if ($entries.Count -ne 1)
        {
            return $null
        }
        return $entries[0]
    }
}
