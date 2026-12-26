class notion_checkbox_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#checkbox
{
    [bool] $checkbox = $false

    # $true, $false or their names as text. For PowerShell every text is true, also "False" from a CSV file.
    notion_checkbox_page_property($checkbox) : base("checkbox")
    {
        $isChecked = $false
        if ($checkbox -is [bool] -or $checkbox -is [switch])
        {
            $isChecked = [bool]$checkbox
        }
        elseif ($null -ne $checkbox -and -not ($checkbox -is [string] -and [bool]::TryParse($checkbox, [ref]$isChecked)))
        {
            throw [System.ArgumentException]::new("The value of a checkbox is '$checkbox', not true or false.")
        }
        $this.checkbox = $isChecked
    }


    static [notion_checkbox_page_property] ConvertFromObject($Value)
    {
        $notion_checkbox_page_property = [notion_checkbox_page_property]::new($Value.checkbox)
        return $notion_checkbox_page_property
    }
}
