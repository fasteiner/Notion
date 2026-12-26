class notion_date_page_property_structure
# https://developers.notion.com/reference/page-property-values#date
# The date of a date property, also of a formula, a rollup and a verification.
{
    # A day (yyyy-MM-dd) or a time. No type: a [string] would turn $null into "", which the API refuses.
    $start
    # $null when there is no end
    $end
    # An IANA time zone, such as Europe/Vienna; start and end are then the local time there
    $time_zone

    notion_date_page_property_structure()
    {
    }

    notion_date_page_property_structure($start, $end)
    {
        $this.SetDate($start, $end, $null)
    }

    notion_date_page_property_structure($start, $end, $time_zone)
    {
        $this.SetDate($start, $end, $time_zone)
    }

    hidden [void] SetDate($start, $end, $time_zone)
    {
        $this.time_zone = $time_zone ? $time_zone : $null
        $this.start = $this.FormatDate($start, "start")
        # end is optional
        $this.end = $end ? $this.FormatDate($end, "end") : $null
    }

    # A text as the API takes it. [datetime] and text without an offset are the local time here,
    # with a time zone the local time there. An offset is kept.
    hidden [string] FormatDate($Value, [string]$fieldName)
    {
        $culture = [cultureinfo]::InvariantCulture
        if ($Value -is [System.DateTimeOffset])
        {
            $Value = $Value.ToString("yyyy-MM-ddTHH:mm:ss.fffzzz", $culture)
        }
        elseif ($Value -is [datetime])
        {
            if (-not $this.time_zone)
            {
                return ConvertTo-NotionFormattedDateTime -InputDate $Value -fieldName $fieldName
            }
            $Value = $Value.ToString("yyyy-MM-ddTHH:mm:ss.fff", $culture)
        }
        $parts = [regex]::Match("$Value", '^\d{4}-\d{2}-\d{2}(?<time>T\d{2}:\d{2}(:\d{2}(\.\d{1,7})?)?(?<offset>Z|[+-]\d{2}:\d{2})?)?$')
        $parsed = [datetime]::MinValue
        if (-not $parts.Success -or -not [datetime]::TryParse($Value, $culture, [System.Globalization.DateTimeStyles]::None, [ref]$parsed))
        {
            throw [System.ArgumentException]::new("The $fieldName of the date is '$Value', not a day like 2026-09-15 or a time like 2026-09-15T09:00:00+02:00.")
        }
        $hasTime = $parts.Groups["time"].Success
        $hasOffset = $parts.Groups["offset"].Success
        if ($this.time_zone -and ($hasOffset -or -not $hasTime))
        {
            throw [System.ArgumentException]::new("The $fieldName of the date is '$Value'. With a time zone it has to be a time without an offset, like 2026-09-15T09:00:00.")
        }
        if ($hasTime -and -not $hasOffset -and -not $this.time_zone)
        {
            return ConvertTo-NotionFormattedDateTime -InputDate $parsed -fieldName $fieldName
        }
        return $Value
    }

    # $null when there is no date
    [hashtable] ToRequest()
    {
        if (-not $this.start)
        {
            return $null
        }
        return @{
            start     = $this.FormatDate($this.start, "start")
            end       = $this.end ? $this.FormatDate($this.end, "end") : $null
            time_zone = $this.time_zone ? $this.time_zone : $null
        }
    }

    static [notion_date_page_property_structure] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_date_page_property_structure])
        {
            return $Value
        }
        if ($Value -is [string] -or $Value -is [datetime] -or $Value -is [System.DateTimeOffset])
        {
            return [notion_date_page_property_structure]::new($Value, $null)
        }
        return [notion_date_page_property_structure]::new($Value.start, $Value.end, $Value.time_zone)
    }
}

class notion_date_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#date
{
    # $null when the property is empty
    [notion_date_page_property_structure] $date

    notion_date_page_property() : base("date")
    {
        $this.date = [notion_date_page_property_structure]::new()
    }

    # [notion_date_page_property]::new("2026-09-15", $null) is a whole day,
    # [notion_date_page_property]::new((Get-Date), $null) a time
    notion_date_page_property($start, $end) : base("date")
    {
        $this.date = [notion_date_page_property_structure]::new($start, $end)
    }

    notion_date_page_property($start, $end, $time_zone) : base("date")
    {
        $this.date = [notion_date_page_property_structure]::new($start, $end, $time_zone)
    }

    [hashtable] ToRequest()
    {
        return @{ date = $this.date ? $this.date.ToRequest() : $null }
    }

    static [notion_date_page_property] ConvertFromObject($Value)
    {
        $date_obj = [notion_date_page_property]::new()
        $date_obj.date = [notion_date_page_property_structure]::ConvertFromObject($Value.date)
        return $date_obj
    }
}
