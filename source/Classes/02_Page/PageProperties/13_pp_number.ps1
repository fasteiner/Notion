class notion_number_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#number
{
    # $null when the property is empty
    [Nullable[double]] $number

    # A number, or a text with one, written with a point: 1.5. PowerShell reads "1,5" as 15 and an empty text as 0.
    notion_number_page_property($number) : base("number")
    {
        if ($number -is [bool])
        {
            throw [System.ArgumentException]::new("The value of a number is '$number', not a number.")
        }
        if ($number -is [string])
        {
            if ([string]::IsNullOrWhiteSpace($number))
            {
                return
            }
            $parsed = [double]0
            if (-not [double]::TryParse($number, [System.Globalization.NumberStyles]::Float, [cultureinfo]::InvariantCulture, [ref]$parsed))
            {
                throw [System.ArgumentException]::new("The value of a number is '$number', not a number such as 1.5.")
            }
            $this.number = $parsed
            return
        }
        $this.number = $number
    }

    static [notion_number_page_property] ConvertFromObject($Value)
    {
        return [notion_number_page_property]::new($Value.number)
    }
}
