class notion_databaseproperties : hashtable
# https://developers.notion.com/reference/page-property-values
{
    #[notion_page_property_type] $Type

    notion_databaseproperties()
    {
    }

    
    [void] Add([object] $Key, [object] $Value)
    {
        if ($Value -isnot [DatabasePropertiesBase])
        {
            throw [System.ArgumentException]::new("The value of the database property '$Key' must be a database property, such as [notion_number_database_property]. To remove a property, use MarkForRemoval().")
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

    # Reads one value. An error says which property it is about.
    hidden static [DatabasePropertiesBase] ConvertValue([string] $name, $Value)
    {
        try
        {
            return [DatabasePropertiesBase]::ConvertFromObject($Value)
        }
        catch
        {
            throw New-NotionPropertyException -Name $name -Exception $_.Exception
        }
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
        $propertynames = $isDictionary ? @($Value.get_Keys()) : @($Value.PSObject.Properties.ForEach({ $_.Name }))
        foreach ($key in $propertynames)
        {
            $item = $isDictionary ? $Value[$key] : $Value.PSObject.Properties[$key].Value
            if ($null -eq $item)
            {
                $dbproperties.MarkForRemoval($key)
                continue
            }
            $dbproperties.Add($key, [notion_databaseproperties]::ConvertValue($key, $item))
        }
        return $dbproperties
    }

    # The properties as Create database and Update database take them. Null removes a property and
    # stands only for those of GetRemovals(). Without those of GetSkipped().
    [hashtable] ToRequest()
    {
        # The names of two columns can differ only in case.
        $request = [hashtable]::new([System.StringComparer]::Ordinal)
        foreach ($entry in ([hashtable]$this).GetEnumerator())
        {
            if ($null -eq $entry.Value)
            {
                $request[$entry.Key] = $null
                continue
            }
            $property = [notion_databaseproperties]::ConvertValue($entry.Key, $entry.Value)
            if ($property.CanWrite())
            {
                try
                {
                    $request[$entry.Key] = $property.ToRequest()
                }
                catch
                {
                    throw New-NotionPropertyException -Name $entry.Key -Exception $_.Exception
                }
                [DatabasePropertiesBase]::AddDescription($request[$entry.Key], $property)
                if ($property.name -and $property.name -cne $entry.Key)
                {
                    # The new name of the property
                    $request[$entry.Key].name = $property.name
                }
            }
        }
        return $request
    }

    # The names of the properties that cannot be sent: unknown types, buttons and verifications
    [string[]] GetSkipped()
    {
        return @(foreach ($entry in ([hashtable]$this).GetEnumerator())
            {
                if ($null -ne $entry.Value -and -not [notion_databaseproperties]::ConvertValue($entry.Key, $entry.Value).CanWrite())
                {
                    $entry.Key
                }
            })
    }
}
