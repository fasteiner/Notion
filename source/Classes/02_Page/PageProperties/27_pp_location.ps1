class notion_location_page_property : PagePropertiesBase
# Read only. The value is not documented, it is kept as the API returns it.
{
    [object] $location

    notion_location_page_property($location) : base("location")
    {
        $this.location = $location
    }

    [bool] IsReadOnly()
    {
        return $true
    }

    static [notion_location_page_property] ConvertFromObject($Value)
    {
        return [notion_location_page_property]::new($Value.location)
    }
}
