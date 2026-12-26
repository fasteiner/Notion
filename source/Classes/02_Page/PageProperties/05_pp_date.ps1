class notion_date_page_property_structure 
# https://developers.notion.com/reference/page-property-values#date
{
    [string] $end
    [string] $start
    # An IANA time zone, e.g. "Europe/Vienna": start and end are the local time there, without an offset.
    [string] $time_zone

    notion_date_page_property_structure() 
    {
    }

    notion_date_page_property_structure($start, $end)
    {
        $this.setPeriod($start, $end, $null)
    }

    notion_date_page_property_structure($start, $end, $time_zone)
    {
        $this.setPeriod($start, $end, $time_zone)
    }

    hidden [void] setPeriod($start, $end, $time_zone)
    {
        $this.start = [notion_date_page_property_structure]::Format($start, "start", $time_zone)
        #end is optional
        if ($end)
        {
            $this.end = [notion_date_page_property_structure]::Format($end, "end", $time_zone)
        }
        if ($time_zone)
        {
            $this.time_zone = $time_zone
        }
    }

    hidden static [string] Format($InputDate, [string] $fieldName, $time_zone)
    {
        if ($time_zone)
        {
            # The local time of the time zone must not be converted to UTC.
            if ($InputDate -is [string])
            {
                return $InputDate
            }
            if ($InputDate -is [datetime] -and $InputDate.Kind -eq [System.DateTimeKind]::Unspecified)
            {
                return $InputDate.ToString("yyyy-MM-ddTHH:mm:ss.fff", [cultureinfo]::InvariantCulture)
            }
        }
        return ConvertTo-NotionFormattedDateTime -InputDate $InputDate -fieldName $fieldName
    }

    static [notion_date_page_property_structure] ConvertFromObject($Value)
    {
        if ($null -eq $Value)
        {
            # no date is set
            return $null
        }
        if ($Value -is [notion_date_page_property_structure])
        {
            return $Value
        }
        if ($Value -is [string] -or $Value -is [datetime])
        {
            return [notion_date_page_property_structure]::new($Value, $null)
        }
        return [notion_date_page_property_structure]::new($Value.start, $Value.end, $Value.time_zone)
    }
}
class notion_date_page_property : PagePropertiesBase
{
    # https://developers.notion.com/reference/page-property-values#date
    [notion_date_page_property_structure] $date

    notion_date_page_property() : base("date")
    {
        $this.date = [notion_date_page_property_structure]::new()
    }

    notion_date_page_property($start, $end) : base("date")
    {
        $this.date = [notion_date_page_property_structure]::new($start, $end)
    }

    notion_date_page_property($start, $end, $time_zone) : base("date")
    {
        $this.date = [notion_date_page_property_structure]::new($start, $end, $time_zone)
    }

    static [notion_date_page_property] ConvertFromObject($Value)
    {
        Write-Verbose "[notion_date_page_property]::ConvertFromObject($($Value | ConvertTo-Json -Depth 10))"
        $date_obj = [notion_date_page_property]::new()
        $date_obj.date = [notion_date_page_property_structure]::ConvertFromObject($Value.date)
        return $date_obj
    }
    
}
