class notion_databaseproperties : hashtable
# https://developers.notion.com/reference/page-property-values
{
    #[notion_page_property_type] $Type

    notion_databaseproperties()
    {
    }

    
    [void] Add([object] $Key, [object] $Value)
    {
        if (!$value)
        {
            Write-Error "Value cannot be null" -Category InvalidData -TargetObject $Value -RecommendedAction "Provide a valid DatabasePropertiesBase object or null"
            return
        }
        if (($value) -and (-not ($Value -is [DatabasePropertiesBase])))
        {
            Write-Error "Value must be of type DatabasePropertiesBase" -Category InvalidType -TargetObject $Value -RecommendedAction "Use a class that inherits from DatabasePropertiesBase"
        }
        # Call the base Add method
        ([hashtable] $this).Add($Key, $Value)
    }

    static [notion_databaseproperties] ConvertFromObject($Value)
    {
        $dbproperties = [notion_databaseproperties]::new()
        if (!$Value)
        {
            return $dbproperties
        }
        if ($Value -is [notion_databaseproperties])
        {
            return $Value
        }
        foreach ($key in (Get-NotionPropertyName -InputObject $Value))
        {
            $dbproperties.Add($key, [DatabasePropertiesBase]::ConvertFromObject($Value.$key))
        }
        return $dbproperties
    }
}
