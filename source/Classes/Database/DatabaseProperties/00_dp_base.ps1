class DatabasePropertiesBase
# https://developers.notion.com/reference/property-object
{
    [string] $id = [NullString]::Value
    [string] $name = [NullString]::Value
    # $null: there is none, or it is not known; it is not sent. An empty text removes the description in Notion.
    [object] $description
    [string] $type

    DatabasePropertiesBase()
    {
    }

    DatabasePropertiesBase([string]$type)
    {
        $this.type = $type
    }

    DatabasePropertiesBase([string]$id, [string]$name, [string]$type)
    {
        $this.id = $id
        $this.name = $name
        $this.type = $type
    }

    # The class of a type by its name: "rich_text" is a notion_rich_text_database_property.
    # A new type only needs a class that follows this rule. $null: there is no such class.
    hidden static [type] GetPropertyClass([string] $type)
    {
        if ($type -notmatch '^[a-z0-9_]+$')
        {
            return $null
        }
        $class = "notion_$($type)_database_property" -as [type]
        if ($null -eq $class -or -not $class.IsSubclassOf([DatabasePropertiesBase]))
        {
            return $null
        }
        return $class
    }

    # The type of a property in the form of the Notion examples, @{ number = @{} }: the only key with a class.
    hidden static [string] GetTypeFromKey($Value)
    {
        $keys = $Value -is [System.Collections.IDictionary] ? $Value.get_Keys() : $Value.PSObject.Properties.Name
        $types = @($keys | Where-Object { $_ -ne "unsupported" -and [DatabasePropertiesBase]::GetPropertyClass($_) })
        if ($types.Count -ne 1)
        {
            throw [System.ArgumentException]::new("The value is not a database property: 'type' is missing. Use New-NotionDatabaseProperty or name the type, for example @{ number = @{} }.")
        }
        return $types[0].ToLowerInvariant()
    }

    static [DatabasePropertiesBase] ConvertFromObject($Value)
    {
        if ($Value -is [DatabasePropertiesBase])
        {
            return $Value
        }
        if ($null -eq $Value)
        {
            throw [System.ArgumentException]::new("The value is not a database property: it is null.")
        }
        $names = $Value -is [System.Collections.IDictionary] ? @($Value.get_Keys()) : @($Value.PSObject.Properties.Name)
        if ($names.Count -eq 1 -and $names[0] -eq "name" -and $Value.name)
        {
            # Only a new name, @{ name = "Hours" }
            return [DatabasePropertiesBase]::new([NullString]::Value, $Value.name, [NullString]::Value)
        }
        if (-not $Value.type)
        {
            $kind = [DatabasePropertiesBase]::GetTypeFromKey($Value)
            Assert-NotionField -Value $Value -Name $kind
            $Value = @{ id = $Value.id; name = $Value.name; description = $Value.description; type = $kind; $kind = $Value.$kind }
        }
        $property = $null
        $class = [DatabasePropertiesBase]::GetPropertyClass($Value.type)
        if ($class)
        {
            try
            {
                # @{ type = "select" } is a property without options, but options in a wrong field would be lost
                $kind = ([string]$Value.type).ToLowerInvariant()
                if ($null -eq $Value.$kind)
                {
                    Assert-NotionField -Value $Value -Name $kind -Known "name", "description"
                }
                $property = $class::ConvertFromObject($Value)
                if (-not $Value.id)
                {
                    Write-NotionIgnoredFieldWarning -Value $Value.$kind -Result $property.$kind -Name $kind
                }
            }
            catch
            {
                # What the API returns has an id: one column that cannot be read must not cost the database.
                # Without an id it is the input of the caller, who has to know.
                if (-not $Value.id)
                {
                    throw
                }
                Write-Verbose "Database property '$($Value.name)' of type '$($Value.type)' could not be read: $($_.Exception.Message)"
            }
        }
        elseif (-not $Value.id)
        {
            throw [System.ArgumentException]::new("Unknown type of a database property: '$($Value.type)'")
        }
        if ($null -eq $property)
        {
            $property = [notion_unsupported_database_property]::ConvertFromObject($Value)
        }
        $property.id = $Value.id ?? [NullString]::Value
        $property.name = $Value.name ?? [NullString]::Value
        $property.description = $Value.description
        return $property
    }

    # $false: the API does not take this type.
    [bool] CanWrite()
    {
        return $this.type -notin "button", "last_visited_time", "location", "unsupported", "verification"
    }

    # The property as the API takes it: only the configuration of the type.
    [hashtable] ToRequest()
    {
        return $this.type ? @{ $this.type = $this.($this.type) } : @{ name = $this.name }
    }

    # Notion refuses an empty description and takes $null to remove it.
    hidden static [void] AddDescription([hashtable] $request, $source)
    {
        if ($null -ne $source.description)
        {
            $request.description = ($source.description -eq "") ? $null : $source.description
        }
    }

    # Throws if there is no room for another option
    hidden static [void] AssertOptionLimit($options, [string] $type)
    {
        if ($options.Count -ge 1000)
        {
            throw [System.ArgumentException]::new("A $type property takes up to 1000 options.")
        }
    }

    # The API refuses an id and a group that are null.
    # Notion removes the options that are missing in a list, and keeps all of them without a list.
    # So $null (not given) is not sent as an empty list, and no color is not sent as "default".
    hidden static [hashtable] GetOptionsRequest($options)
    {
        if ($null -eq $options)
        {
            return @{}
        }
        return @{
            options = @(foreach ($option in $options)
                {
                    if (-not $option.name -and -not $option.id)
                    {
                        throw [System.ArgumentException]::new("An option needs a name or an id.")
                    }
                    $request = @{}
                    if ($option.name)
                    {
                        $request.name = $option.name
                    }
                    if ($null -ne $option.color)
                    {
                        $request.color = $option.color
                    }
                    if ($option.id)
                    {
                        $request.id = $option.id
                    }
                    # Without the group, an existing option keeps it, but a new one goes into "To-do". An option that was
                    # read from another database is new and has an ID as well. A group that was renamed in Notion is
                    # left out: Notion takes only the original names.
                    if ($option.group -and ($option.group -cin "To-do", "In progress", "Complete" -or $option.group -cne $option.read_group))
                    {
                        $request.group = $option.group
                    }
                    [DatabasePropertiesBase]::AddDescription($request, $option)
                    $request
                })
        }
    }
}

class notion_unsupported_database_property : DatabasePropertiesBase
# A column this module has no class for, or whose configuration it could not read. It is never sent,
# and above all never as null: that would delete the column with all its values.
{
    # The type as the API names it
    [string] $original_type
    # The property as the API returned it
    [object] $raw

    notion_unsupported_database_property() : base("unsupported")
    {
    }

    static [notion_unsupported_database_property] ConvertFromObject($Value)
    {
        $unsupported_obj = [notion_unsupported_database_property]::new()
        $unsupported_obj.original_type = $Value.type
        $unsupported_obj.raw = $Value
        return $unsupported_obj
    }
}
