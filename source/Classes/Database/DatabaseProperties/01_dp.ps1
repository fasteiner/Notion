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

    # Notion removes a property, with its values on all pages, when it is sent as null.
    # Only this method does that, so a value that could not be converted never removes anything.
    [void] MarkForRemoval([string] $NameOrId)
    {
        $this[$NameOrId] = $null
    }

    # Names or ids of the properties that will be removed
    [string[]] GetRemovals()
    {
        return @(foreach ($entry in $this.GetEnumerator())
            {
                if ($null -eq $entry.Value)
                {
                    $entry.Key
                }
            })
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
        # An object from JSON has only the names of the database, so none of them may be filtered:
        # a property can be called "Count" or "Keys".
        $isDictionary = $Value -is [System.Collections.IDictionary]
        $propertynames = $isDictionary ? @($Value.get_Keys()) : @($Value.PSObject.Properties.Name)
        foreach ($key in $propertynames)
        {
            $item = $isDictionary ? $Value[$key] : $Value.PSObject.Properties[$key].Value
            if ($null -eq $item)
            {
                $dbproperties.MarkForRemoval($key)
                continue
            }
            $property = [DatabasePropertiesBase]::ConvertFromObject($item)
            # The conversion has written an error for a type it does not know
            if ($null -ne $property)
            {
                $dbproperties.Add($key, $property)
            }
        }
        return $dbproperties
    }
}
