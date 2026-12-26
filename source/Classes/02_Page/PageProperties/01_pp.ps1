class notion_pageproperties : hashtable
# https://developers.notion.com/reference/page-property-values
{
    #[notion_page_property_type] $Type

    notion_pageproperties()
    {
    }

    [void] Add([object] $Key, [object] $Value)
    {
        if (-not ($Value -is [PagePropertiesBase]))
        {
            Write-Error "Value must be of type PagePropertiesBase" -Category InvalidType -TargetObject $Value -RecommendedAction "Use a class that inherits from PagePropertiesBase"
        }
        # Call the base Add method
        ([hashtable] $this).Add($Key, $Value)
    }

    static [notion_pageproperties] ConvertFromObject($Value)
    {
        $pageproperties = [notion_pageproperties]::new()
        # A partial page (only object and id) comes without properties.
        if ($null -eq $Value)
        {
            return $pageproperties
        }
        # Not $Value.Keys or $Value.$key: a column can have the name of a member (Count, Keys).
        if ($Value -is [System.Collections.IDictionary])
        {
            foreach ($entry in $Value.GetEnumerator())
            {
                $pageproperties.Add($entry.Key, [PagePropertiesBase]::ConvertFromObject($entry.Value))
            }
        }
        else
        {
            foreach ($property in $Value.PSObject.Properties)
            {
                $pageproperties.Add($property.Name, [PagePropertiesBase]::ConvertFromObject($property.Value))
            }
        }
        return $pageproperties
    }
}
