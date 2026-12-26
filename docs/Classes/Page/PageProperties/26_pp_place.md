# PageProperty: Place

[API Reference](https://developers.notion.com/reference/page-property-values#place)

```mermaid
classDiagram
    class notion_place {
        [double] $lat
        [double] $lon
        [string] $name
        [string] $address
        [string] $aws_place_id
        [string] $google_place_id
        ConvertFromObject()
    }
    class notion_place_page_property {
        [notion_place] $place
        ToRequest()
        ConvertFromObject()
    }
    `notion_place` <.. `notion_place_page_property`:uses
    `PagePropertiesBase` --|> `notion_place_page_property`:inherits
```

A place on the map. `lat` and `lon` are mandatory, the API does not look them up from a name or an address. `place` is `$null` when the property is empty.

```powershell
Update-NotionPage -PageId $pageId -Properties @{ Place = @{ type = 'place'; place = @{ lat = 48.2082; lon = 16.3738; name = 'Vienna' } } }
```

## Related Classes

- [PagePropertiesBase](./00_pp_base.md)
