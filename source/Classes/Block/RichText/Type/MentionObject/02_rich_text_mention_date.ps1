class rich_text_mention_date_structure
# https://developers.notion.com/reference/rich-text#date-mention-type-object
{
    # A day (yyyy-MM-dd) or a moment in ISO 8601.
    # No types here: a [string] would turn a missing value into "", which the API refuses.
    $start
    $end
    # IANA time zone, e.g. Europe/Vienna
    $time_zone

    rich_text_mention_date_structure()
    {
    }

    rich_text_mention_date_structure($start)
    {
        $this.start = [rich_text_mention_date_structure]::FormatDate($start)
    }

    rich_text_mention_date_structure($start, $end)
    {
        $this.start = [rich_text_mention_date_structure]::FormatDate($start)
        $this.end = [rich_text_mention_date_structure]::FormatDate($end)
    }

    rich_text_mention_date_structure($start, $end, $time_zone)
    {
        $this.start = [rich_text_mention_date_structure]::FormatDate($start)
        $this.end = [rich_text_mention_date_structure]::FormatDate($end)
        $this.time_zone = $time_zone ? $time_zone : $null
    }

    # Text stays as it is, so that a day stays a day. Midnight without a time zone is a day.
    hidden static [object] FormatDate($Value)
    {
        if ($null -eq $Value -or "" -eq $Value)
        {
            return $null
        }
        if ($Value -isnot [datetime])
        {
            return [string]$Value
        }
        if ($Value.Kind -eq [System.DateTimeKind]::Unspecified -and $Value.TimeOfDay -eq [timespan]::Zero)
        {
            return $Value.ToString("yyyy-MM-dd", [cultureinfo]::InvariantCulture)
        }
        return $Value.ToString("yyyy-MM-ddTHH:mm:ss.fffK", [cultureinfo]::InvariantCulture)
    }

    static [rich_text_mention_date_structure] ConvertFromObject($Value)
    {
        return [rich_text_mention_date_structure]::new($Value.start, $Value.end, $Value.time_zone)
    }
}

class rich_text_mention_date : rich_text_mention_base
# https://developers.notion.com/reference/rich-text#mention
{
    [rich_text_mention_date_structure] $date

    rich_text_mention_date() : base("date")
    {
    }

    rich_text_mention_date([rich_text_mention_date_structure] $date) : base("date")
    {
        $this.date = $date
    }

    rich_text_mention_date($start) : base("date")
    {
        $this.date = [rich_text_mention_date_structure]::new($start)
    }

    rich_text_mention_date($start, $end) : base("date")
    {
        $this.date = [rich_text_mention_date_structure]::new($start, $end)
    }

    # Expects the content of the mention: { "start": "2022-12-16", "end": null }
    static [rich_text_mention_date] ConvertFromObject($Value)
    {
        $mention = [rich_text_mention_date]::new()
        $mention.date = [rich_text_mention_date_structure]::ConvertFromObject($Value)
        return $mention
    }

    hidden [PSCustomObject] GetRequestContent()
    {
        $content = [PSCustomObject]@{ start = $this.date.start }
        foreach ($name in @("end", "time_zone"))
        {
            if ($this.date.$name)
            {
                $content | Add-Member -MemberType NoteProperty -Name $name -Value $this.date.$name
            }
        }
        return $content
    }
}
