# PageProperty: Date

[API Reference](https://developers.notion.com/reference/page-property-values#date)

```mermaid
classDiagram
    class notion_date_page_property_structure {
        $start
        $end
        $time_zone
        ToRequest()
        ConvertFromObject()
    }
    class notion_date_page_property {
        [notion_date_page_property_structure] $date
        ToRequest()
        ConvertFromObject()
    }
    `PagePropertiesBase` --|> `notion_date_page_property`:inherits
    `notion_date_page_property` ..> `notion_date_page_property_structure`:uses
```

## Remarks

`$date` is `$null` if the property is empty. The dates of formulas, rollups, verifications and mentions use
`notion_date_page_property_structure`, too.

| Given | Sent |
| --- | --- |
| `"2026-09-15"` | a whole day, unchanged |
| `"2026-09-15T09:00:00+02:00"` | the time with its offset, unchanged |
| `[DateTimeOffset]` | the time with its offset |
| `[datetime]`, or a text with a time but no offset | the local time, converted to UTC |
| a time without an offset, and a `time_zone` such as `Europe/Vienna` | the local time of that zone |

A `[datetime]` is always a time. For a whole day, use a text. Any other text throws, and so does a day or an offset together
with a `time_zone`.

```powershell
[notion_date_page_property]::new("2026-09-15", $null)
[notion_date_page_property]::new("2026-09-15T09:00:00", "2026-09-15T10:00:00", "Europe/Vienna")
```

## Related Classes

- [PagePropertiesBase](./00_pp_base.md)
