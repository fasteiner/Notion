class notion_number_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#number
{
    # $null when the property is empty
    [Nullable[double]] $number

    notion_number_page_property($number) : base("number")
    {
        $this.number = $number
    }

    static [notion_number_page_property] ConvertFromObject($Value)
    {
        return [notion_number_page_property]::new($Value.number)
    }
}
