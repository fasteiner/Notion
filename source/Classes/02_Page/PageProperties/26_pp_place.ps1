class notion_place
# https://developers.notion.com/reference/page-property-values#place
{
    [ValidateRange(-90.0, 90.0)]
    [double] $lat
    [ValidateRange(-180.0, 180.0)]
    [double] $lon
    [string] $name
    [string] $address
    [string] $aws_place_id
    [string] $google_place_id

    # The API does not look up the coordinates from a name or an address.
    # [notion_place]::new(48.2082, 16.3738)
    notion_place([double] $lat, [double] $lon)
    {
        $this.lat = $lat
        $this.lon = $lon
    }

    # [notion_place]::new(48.2082, 16.3738, "Vienna")
    notion_place([double] $lat, [double] $lon, $name)
    {
        $this.lat = $lat
        $this.lon = $lon
        $this.name = $name ?? [NullString]::Value
    }

    static [notion_place] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_place])
        {
            return $Value
        }
        if ($null -eq $Value.lat -or $null -eq $Value.lon)
        {
            throw [System.ArgumentException]::new("A place needs the coordinates 'lat' and 'lon'.")
        }
        $place = [notion_place]::new($Value.lat, $Value.lon, $Value.name)
        $place.address = $Value.address ?? [NullString]::Value
        $place.aws_place_id = $Value.aws_place_id ?? [NullString]::Value
        $place.google_place_id = $Value.google_place_id ?? [NullString]::Value
        return $place
    }
}

class notion_place_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#place
{
    # $null when the property is empty
    [notion_place] $place

    notion_place_page_property($place) : base("place")
    {
        $this.place = [notion_place]::ConvertFromObject($place)
    }

    # Without the empty fields. $null clears the place.
    [hashtable] ToRequest()
    {
        if ($null -eq $this.place)
        {
            return @{ place = $null }
        }
        $request = @{ lat = $this.place.lat; lon = $this.place.lon }
        foreach ($field in "name", "address", "aws_place_id", "google_place_id")
        {
            if ($this.place.$field)
            {
                $request[$field] = $this.place.$field
            }
        }
        return @{ place = $request }
    }

    static [notion_place_page_property] ConvertFromObject($Value)
    {
        return [notion_place_page_property]::new($Value.place)
    }
}
