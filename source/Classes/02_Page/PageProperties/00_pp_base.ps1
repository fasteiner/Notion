class PagePropertiesBase
# https://developers.notion.com/reference/page-property-values
{
    [string] $id = [NullString]::Value
    [string] $type
    # Notion can have cut off the value: a page answer has at most 25 people, and as many mentions.
    # Sending it would remove the others. It stays so when the value is changed; a new property can be sent.
    # A table next to the objects, because ConvertTo-Json also writes hidden fields.
    hidden static [System.Runtime.CompilerServices.ConditionalWeakTable[object, object]] $cutOff = [System.Runtime.CompilerServices.ConditionalWeakTable[object, object]]::new()

    PagePropertiesBase([string]$type)
    {
        $this.type = $type
    }

    PagePropertiesBase([string]$id, [string]$type)
    {
        $this.id = $id
        $this.type = $type
    }

    # The class of a type by its name: "rich_text" is a notion_rich_text_page_property.
    # A new type only needs a class that follows this rule. $null: there is no such class.
    hidden static [type] GetPropertyClass([string] $type)
    {
        if ($type -notmatch '^[a-z0-9_]+$')
        {
            return $null
        }
        $class = "notion_$($type)_page_property" -as [type]
        if ($null -eq $class -or -not $class.IsSubclassOf([PagePropertiesBase]))
        {
            return $null
        }
        return $class
    }

    # The type of a value in the form of the Notion examples, @{ number = 5 }: the only key with a class.
    hidden static [string] GetTypeFromKey($Value)
    {
        $keys = $Value -is [System.Collections.IDictionary] ? $Value.get_Keys() : $Value.PSObject.Properties.Name
        $types = @($keys | Where-Object { $_ -ne "unsupported" -and [PagePropertiesBase]::GetPropertyClass($_) })
        if ($types.Count -ne 1)
        {
            throw [System.ArgumentException]::new("The value is not a page property: 'type' is missing. Name the type with the value, for example @{ number = 5 } or @{ select = @{ name = 'Open' } }.")
        }
        return $types[0].ToLowerInvariant()
    }

    static [PagePropertiesBase] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [PagePropertiesBase])
        {
            return $Value
        }
        if (-not $Value.type)
        {
            $kind = [PagePropertiesBase]::GetTypeFromKey($Value)
            Assert-NotionField -Value $Value -Name $kind
            $Value = @{ id = $Value.id; type = $kind; $kind = $Value.$kind }
        }
        $property = $null
        $class = [PagePropertiesBase]::GetPropertyClass($Value.type)
        if ($class)
        {
            try
            {
                # Without this, a wrong name such as @{ type = "number"; value = 5 } would clear the value in Notion
                $kind = ([string]$Value.type).ToLowerInvariant()
                if ($null -eq $Value.$kind)
                {
                    Assert-NotionField -Value $Value -Name $kind
                }
                $property = $class::ConvertFromObject($Value)
                if (-not $Value.id)
                {
                    Write-NotionIgnoredFieldWarning -Value $Value.$kind -Result $property.$kind -Name $kind
                }
            }
            catch
            {
                # What the API returns has an id: one value that cannot be read must not cost the page.
                # Without an id it is the input of the caller, who has to know.
                if (-not $Value.id)
                {
                    throw
                }
                Write-Verbose "Page property '$($Value.id)' of type '$($Value.type)' could not be read: $($_.Exception.Message)"
            }
        }
        elseif (-not $Value.id)
        {
            throw [System.ArgumentException]::new("Unknown type of a page property: '$($Value.type)'")
        }
        if ($null -eq $property)
        {
            $property = [notion_unsupported_page_property]::ConvertFromObject($Value)
        }
        $property.id = $Value.id ?? [NullString]::Value
        if ($property.id -and $property.CountLimited() -ge 25)
        {
            [PagePropertiesBase]::cutOff.Add($property, $true)
        }
        return $property
    }

    # The answer of "Retrieve a page property item": one value, or a list with the parts of one.
    # The list must have the results of all pages and the property_item of the last one.
    # https://developers.notion.com/reference/property-item-object
    static [PagePropertiesBase] ConvertFromPropertyItem($Value)
    {
        if ($Value.object -ne "list")
        {
            return [PagePropertiesBase]::ConvertFromObject($Value)
        }
        $item = $Value.property_item
        $kind = $item.type
        $content = $item.$kind
        if ($kind -ne "rollup")
        {
            $content = @(foreach ($part in $Value.results) { $part.$kind })
        }
        elseif ($content.type -in "array", "unsupported")
        {
            # The values of the related pages; Notion does not calculate every function here.
            $content = @{ type = $content.type; array = @($Value.results); unsupported = $content.unsupported; function = $content.function }
        }
        $property = [PagePropertiesBase]::ConvertFromObject(@{ id = $item.id; type = $kind; $kind = $content })
        if ($property -is [notion_unsupported_page_property])
        {
            $property.raw = $Value
        }
        # This answer has all entries, unlike that of a page.
        $null = [PagePropertiesBase]::cutOff.Remove($property)
        return $property
    }

    # Only Notion sets these; the API refuses them in a request.
    [bool] IsReadOnly()
    {
        return $this.type -in "button", "created_by", "created_time", "formula", "last_edited_by", "last_edited_time", "rollup", "unique_id"
    }

    # $false: sending the value would lose or change something in Notion.
    [bool] CanWrite()
    {
        return -not $this.IsReadOnly()
    }

    # Notion takes at most 100 entries and refuses the whole request otherwise. What was read from Notion
    # is left out then, more entries of the caller are an error.
    # https://developers.notion.com/reference/request-limits
    hidden [bool] FitsRequest([object[]] $entries)
    {
        if ($entries.Count -le 100)
        {
            return $true
        }
        if ($this.id)
        {
            return $false
        }
        throw [System.ArgumentException]::new("A property of the type '$($this.type)' can have at most 100 entries, not $($entries.Count).")
    }

    hidden [bool] IsCutOff()
    {
        $found = $null
        return [PagePropertiesBase]::cutOff.TryGetValue($this, [ref]$found)
    }

    # The number of entries of which a page answer has at most 25
    hidden [int] CountLimited()
    {
        return 0
    }

    # The property as the API takes it: only the field of the type. $null clears the value.
    [hashtable] ToRequest()
    {
        return @{ $this.type = $this.($this.type) }
    }

    # Notion refuses an entry without an id, with a message that does not say which one it is.
    hidden static [void] AssertId($entry, $Value, [string] $type)
    {
        if (-not $entry.id)
        {
            $names = $Value -is [System.Collections.IDictionary] ? $Value.get_Keys() : $Value.PSObject.Properties.Name
            $given = $Value -is [string] ? "an empty text" : (($names | Sort-Object) -join ", ")
            throw [System.ArgumentException]::new("Every entry of '$type' needs an id. Given instead: $($given ? $given : "nothing").")
        }
    }

    # $false when a piece could not be read, such as a mention without its target, or when Notion does not take it,
    # such as the preview of a link. ToRequest() makes a text of it, which would replace the mention on the page.
    hidden static [bool] IsReadable([rich_text[]] $texts)
    {
        foreach ($text in $texts)
        {
            $content = $null -eq $text ? $null : $text.([string]$text.type)
            if ($null -eq $content -or ($text.type -eq "mention" -and $null -eq $content.([string]$content.type)))
            {
                return $false
            }
            if ($text.type -eq "mention" -and $null -eq $content.GetRequestContent())
            {
                return $false
            }
        }
        return $true
    }

    hidden static [int] CountMentions([rich_text[]] $texts)
    {
        return @($texts | Where-Object { $_.type -eq "mention" }).Count
    }

    hidden static [object[]] GetTextRequest([rich_text[]] $texts)
    {
        return @($texts.Where({ $null -ne $_ }).ForEach({ $_.ToRequest() }))
    }

    # A name instead of the id, so that a changed name counts. The color belongs to the database.
    hidden static [hashtable] GetOptionRequest($option)
    {
        if ($option.name)
        {
            return @{ name = $option.name }
        }
        if ($option.id)
        {
            return @{ id = $option.id }
        }
        if ($null -ne $option)
        {
            throw [System.ArgumentException]::new("An option needs a name or an id. To clear the value, set it to null.")
        }
        return $null
    }
}

class notion_unsupported_page_property : PagePropertiesBase
# A property this module has no class for, or whose value it could not read. It is never sent.
{
    # The type as the API names it
    [string] $original_type
    # The property as the API returned it
    [object] $raw

    notion_unsupported_page_property() : base("unsupported")
    {
    }

    [bool] CanWrite()
    {
        return $false
    }

    static [notion_unsupported_page_property] ConvertFromObject($Value)
    {
        $unsupported_obj = [notion_unsupported_page_property]::new()
        $unsupported_obj.original_type = $Value.type
        $unsupported_obj.raw = $Value
        return $unsupported_obj
    }
}
