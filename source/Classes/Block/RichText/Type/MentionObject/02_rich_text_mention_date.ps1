class rich_text_mention_date : rich_text_mention_base
# https://developers.notion.com/reference/rich-text#mention
# The date has the same class as the date of a date property.
{
    [notion_date_page_property_structure] $date

    rich_text_mention_date() : base("date")
    {
    }

    rich_text_mention_date([notion_date_page_property_structure] $date) : base("date")
    {
        $this.date = $date
    }

    rich_text_mention_date($start) : base("date")
    {
        $this.date = [notion_date_page_property_structure]::new($start, $null)
    }

    rich_text_mention_date($start, $end) : base("date")
    {
        $this.date = [notion_date_page_property_structure]::new($start, $end)
    }

    rich_text_mention_date($start, $end, $time_zone) : base("date")
    {
        $this.date = [notion_date_page_property_structure]::new($start, $end, $time_zone)
    }

    # Expects the content of the mention: { "start": "2022-12-16", "end": null }
    static [rich_text_mention_date] ConvertFromObject($Value)
    {
        $mention = [rich_text_mention_date]::new()
        $mention.date = [notion_date_page_property_structure]::ConvertFromObject($Value)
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
