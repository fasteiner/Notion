class notion_pageproperties : hashtable
# https://developers.notion.com/reference/page-property-values
{
    notion_pageproperties()
    {
    }

    [void] Add([object] $Key, [object] $Value)
    {
        if (-not ($Value -is [PagePropertiesBase]))
        {
            throw [System.ArgumentException]::new("The value of the page property '$Key' must be a page property, such as [notion_number_page_property].")
        }
        # Call the base Add method
        ([hashtable] $this).Add($Key, $Value)
    }

    # Reads one value. An error says which property it is about.
    hidden static [PagePropertiesBase] ConvertValue([string] $name, $Value)
    {
        try
        {
            return [PagePropertiesBase]::ConvertFromObject($Value)
        }
        catch
        {
            throw New-NotionPropertyException -Name $name -Exception $_.Exception
        }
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
                $pageproperties.Add($entry.Key, [notion_pageproperties]::ConvertValue($entry.Key, $entry.Value))
            }
        }
        else
        {
            foreach ($property in $Value.PSObject.Properties)
            {
                $pageproperties.Add($property.Name, [notion_pageproperties]::ConvertValue($property.Name, $property.Value))
            }
        }
        return $pageproperties
    }

    # The properties by name. A value set with [] can still be a plain object.
    hidden [System.Collections.Specialized.OrderedDictionary] GetConverted()
    {
        # The names of two columns can differ only in case.
        $converted = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::Ordinal)
        foreach ($entry in ([hashtable]$this).GetEnumerator())
        {
            if ($null -eq $entry.Value)
            {
                throw [System.ArgumentException]::new("The page property '$($entry.Key)' is null. To clear it, set its value to null, for example `$properties['$($entry.Key)'].number = `$null.")
            }
            $converted.Add($entry.Key, [notion_pageproperties]::ConvertValue($entry.Key, $entry.Value))
        }
        return $converted
    }

    # The properties as Create page and Update page take them. Without what only Notion sets
    # and without the properties of GetSkipped(). Do not remove the null values: they clear a field.
    [hashtable] ToRequest()
    {
        $request = [hashtable]::new([System.StringComparer]::Ordinal)
        foreach ($entry in $this.GetConverted().GetEnumerator())
        {
            try
            {
                if (-not $entry.Value.IsReadOnly() -and $entry.Value.CanWrite())
                {
                    $request[$entry.Key] = $entry.Value.ToRequest()
                }
            }
            catch
            {
                throw New-NotionPropertyException -Name $entry.Key -Exception $_.Exception
            }
        }
        return $request
    }

    # The names of the properties that could be changed in Notion, but not with what is known here:
    # unknown types, relations with more pages than the API returned, verifications by somebody else.
    [string[]] GetSkipped()
    {
        return @(foreach ($entry in $this.GetConverted().GetEnumerator())
            {
                try
                {
                    $isSkipped = -not $entry.Value.IsReadOnly() -and -not $entry.Value.CanWrite()
                }
                catch
                {
                    throw New-NotionPropertyException -Name $entry.Key -Exception $_.Exception
                }
                if ($isSkipped)
                {
                    $entry.Key
                }
            })
    }
}
