class notion_block
# https://developers.notion.com/reference/block
{
    $object = "block"
    $id = $null
    [notion_parent]$parent = $null
    #$after = ""
    $children = @()
    [string]$created_time
    [notion_user]$created_by
    [string]$last_edited_time
    [notion_user]$last_edited_by
    [bool]$archived = $false
    [bool]$in_trash = $false
    [bool]$has_children = $false
    # The fields of a block with an id that were not given, with the default they got: an update must not send it.
    # A table next to the objects, because ConvertTo-Json also writes hidden fields.
    hidden static [System.Runtime.CompilerServices.ConditionalWeakTable[object, object]] $notGiven = [System.Runtime.CompilerServices.ConditionalWeakTable[object, object]]::new()

    notion_block()
    {
    }

    # Adds the payload of a block, e.g. addChild(@{ rich_text = @() }, "paragraph")
    [void] addChild($child, [string] $type)
    {
        if ($child -is [notion_block])
        {
            $this.addChild($child)
            return
        }
        $this.addChild(@{
                "type"  = $type
                "$type" = $child
            })
    }

    # Adds a block. The API expects children inside the type specific object (e.g. paragraph.children).
    # Blocks without such a field keep their children in the property children.
    [void] addChild($child)
    {
        $block = [notion_block]::ConvertFromObject($child)
        if ($null -eq $block)
        {
            return
        }
        $content = $this."$($this.type)"
        if ($null -ne $content -and $content.PSObject.Properties["children"])
        {
            $content.children += $block
        }
        else
        {
            $this.children += $block
        }
        $this.has_children = $true
    }

    [void] addChildren($children)
    {
        foreach ($child in $children)
        {
            $this.addChild($child)
        }
    }

    # $true for a file block whose file is stored by Notion. The API returns its address, but does not accept it.
    [bool] IsHostedFile()
    {
        return $this."$($this.type)" -is [notion_hosted_file]
    }

    # $true for a block from Notion whose children were not read, and which the API does not create without them.
    # A list with only some of its columns would look like the whole one.
    [bool] IsIncomplete()
    {
        if ([string]$this.type -eq "column_list" -and $this.GetChildren().Where({ $_.IsIncomplete() }, "First").Count -gt 0)
        {
            return $true
        }
        return $this.has_children -and [string]$this.type -in @("table", "column_list", "column", "tab") -and $this.GetChildren().Count -eq 0
    }

    # The names of the fields that were not given and still have their default
    hidden [string[]] GetNotGiven()
    {
        $defaults = $null
        if (-not [notion_block]::notGiven.TryGetValue($this, [ref]$defaults))
        {
            return @()
        }
        $content = $this."$($this.type)"
        return @($defaults.get_Keys()).Where({ "$($content.$_)" -ceq $defaults[$_] })
    }

    hidden [void] SetNotGiven($Value)
    {
        # The short forms: a bookmark as its address, a table row as a list of cells
        if ($Value -is [string] -and $this."$($this.type)".PSObject.Properties["url"])
        {
            $Value = @{ url = $Value }
        }
        if ($Value -is [string] -or $Value -is [System.Collections.IList])
        {
            return
        }
        $content = $this."$($this.type)"
        $defaults = @{}
        foreach ($property in $content.PSObject.Properties)
        {
            # Without a default there is nothing to leave out. $null can be the content: synced_from of an original.
            if ($null -eq $Value.($property.Name) -and $null -ne $property.Value)
            {
                $defaults[$property.Name] = "$($property.Value)"
            }
        }
        [notion_block]::notGiven.AddOrUpdate($this, $defaults)
    }

    # For the commands that make a block: the fields that have a default because the parameter was not given.
    # The text is always sent. An empty block has an empty text.
    hidden [void] SetNotGivenParameters([System.Collections.IDictionary] $Parameter)
    {
        $defaults = @{}
        foreach ($property in $this."$($this.type)".PSObject.Properties)
        {
            # is_toggleable belongs to -Toggleable, has_row_header to -HasRowHeader
            $name = ($property.Name -replace "^is_").Replace("_", "")
            if ($property.Name -notin "rich_text", "children" -and $name -notin $Parameter.get_Keys() -and "$($property.Value)" -in "", "False", "default", "plain text")
            {
                $defaults[$property.Name] = "$($property.Value)"
            }
        }
        [notion_block]::notGiven.AddOrUpdate($this, $defaults)
    }

    # $false for blocks the API cannot create: pages and databases have their own endpoints,
    # link previews and files stored by Notion can only be read, blocks of unknown types have no field with their content,
    # and some need their children
    [bool] CanBeCreated()
    {
        $typeName = [string]$this.type
        return $typeName -notin @("child_page", "child_database", "link_preview", "unsupported") -and
        $null -ne $this.PSObject.Properties[$typeName] -and
        -not $this.IsHostedFile() -and
        -not $this.IsIncomplete()
    }

    # The children of the block, from the field of the type (e.g. paragraph.children) and from the block itself
    [notion_block[]] GetChildren()
    {
        $inside = $this."$($this.type)".children
        return @(@($inside) + @($this.children)).Where({ $null -ne $_ }).ForEach({ [notion_block]::ConvertFromObject($_) }).Where({ $null -ne $_ })
    }

    # The block as the API expects it in a request: only object, type and the field of the type.
    # The API rejects everything else, e.g. id, parent, created_by, archived or children beside the field of the type.
    # Children the API cannot create are left out.
    [PSCustomObject] ToRequest()
    {
        $typeName = [string]$this.type
        $source = $this.$typeName
        $content = [PSCustomObject]@{}
        if ($null -ne $source)
        {
            # Rich text knows itself what the API accepts, e.g. for mentions
            $textFields = @($source.PSObject.Properties.Where({ $_.Value -is [rich_text[]] }))
            $content = $source | Select-Object -Property * -ExcludeProperty (@("children") + @($textFields.ForEach({ $_.Name }))) | Remove-NullValuesFromObject
            foreach ($field in $textFields.Where({ $_.Value.Count -gt 0 }))
            {
                $texts = @($field.Value.Where({ $null -ne $_ }).ForEach({ $_.ToRequest() }))
                $content | Add-Member -MemberType NoteProperty -Name $field.Name -Value $texts
            }
            # The expiry time of a file hosted by Notion is read-only
            if ($content.file)
            {
                $content.file.PSObject.Properties.Remove("expiry_time")
            }
            # The API does not accept an icon hosted by Notion. An update without it keeps the icon.
            if ($source.icon -is [notion_hosted_file])
            {
                $content.PSObject.Properties.Remove("icon")
            }
            elseif ($source.icon -is [notion_file])
            {
                $content.icon = $source.icon.ToIconRequest()
            }
            # Only a file block has a name, the API refuses it in the other blocks with a file
            if ($source -is [notion_file] -and $typeName -ne "file")
            {
                $content.PSObject.Properties.Remove("name")
            }
            # An empty text is an empty list: the API requires rich_text, and keeps a caption that is not sent
            foreach ($name in @("rich_text", "caption"))
            {
                $isGiven = $source.PSObject.Properties[$name] -and ($name -eq "rich_text" -or $null -ne $source.$name)
                if ($isGiven -and -not $content.PSObject.Properties[$name])
                {
                    $content | Add-Member -MemberType NoteProperty -Name $name -Value @()
                }
            }
        }
        $requests = @($this.GetChildren().Where({ $_.CanBeCreated() }).ForEach({ $_.ToRequest() }))
        if ($requests.Count -gt 0)
        {
            $content | Add-Member -MemberType NoteProperty -Name "children" -Value $requests
        }
        return [PSCustomObject]@{
            object    = "block"
            type      = $typeName
            $typeName = $content
        }
    }

    # Returns the class for a block type, or $null if there is none.
    # Naming rule: type "to_do" -> class notion_to_do_block, type "synced_block" -> class notion_synced_block
    # A new block type only needs a class that follows this rule.
    hidden static [type] GetBlockClass([string] $type)
    {
        if ($type -cnotmatch '^[a-z0-9_]+$')
        {
            return $null
        }
        $className = "notion_$type"
        if (-not $className.EndsWith("_block"))
        {
            $className += "_block"
        }
        $class = $className -as [type]
        if ($null -eq $class -or -not $class.IsSubclassOf([notion_block]))
        {
            return $null
        }
        return $class
    }

    # A block with text always sends rich_text, and an empty one deletes the text in Notion.
    # A block with an id stands for one in Notion, so its text must be there: @{ checked = $true } alone would delete it.
    # A new block can be empty, but content in a wrong field, such as @{ text = "Hello" }, would be lost.
    hidden static [void] AssertContent([string] $type, $content, [bool] $isInNotion)
    {
        $property = [notion_block]::GetBlockClass($type).GetProperty($type)
        if ($null -eq $content -or $null -eq $property)
        {
            return
        }
        $fields = $property.PropertyType.GetProperties().Name
        $main = @("rich_text", "url", "expression").Where({ $_ -in $fields }, "First")[0]
        if ($content -is [string] -and $main)
        {
            # A bookmark can be given as its address
            if ($main -eq "url")
            {
                return
            }
            throw [System.ArgumentException]::new("The content of a block of the type '$type' cannot be a text alone. Name the field: @{ $main = '$content' }.")
        }
        if (-not $main -or $null -ne $content.$main -or ($isInNotion -and $main -ne "rich_text"))
        {
            return
        }
        $check = @{ Value = $content; Name = $main }
        if (-not $isInNotion)
        {
            # A field of another text block is no content either; it is ignored with a warning
            $check.Known = $fields + @("color", "children", "checked", "icon", "is_toggleable", "language", "caption")
        }
        Assert-NotionField @check
    }

    # Sets the fields that all block types have in common
    hidden [void] SetCommonProperties($Value)
    {
        $this.id = $Value.id
        if ($Value.parent)
        {
            $this.parent = [notion_parent]::ConvertFromObject($Value.parent)
        }
        if ($Value.created_time)
        {
            $this.created_time = ConvertTo-NotionFormattedDateTime -InputDate $Value.created_time -fieldName "created_time"
        }
        if ($Value.created_by)
        {
            $this.created_by = [notion_user]::ConvertFromObject($Value.created_by)
        }
        if ($Value.last_edited_time)
        {
            $this.last_edited_time = ConvertTo-NotionFormattedDateTime -InputDate $Value.last_edited_time -fieldName "last_edited_time"
        }
        if ($Value.last_edited_by)
        {
            $this.last_edited_by = [notion_user]::ConvertFromObject($Value.last_edited_by)
        }
        $this.archived = [bool]$Value.archived
        $this.in_trash = [bool]$Value.in_trash
        if ($null -ne $Value.has_children)
        {
            $this.has_children = $Value.has_children
        }
    }

    # https://developers.notion.com/reference/block#block-type-objects
    static [notion_block] ConvertFromObject($Value)
    {
        if ($null -eq $Value)
        {
            return $null
        }
        if ($Value -is [notion_block])
        {
            return $Value
        }
        if ($Value.object -and $Value.object -ne "block")
        {
            throw [System.ArgumentException]::new("The value is not a Notion block, but an object of the type '$($Value.object)'.")
        }
        if (-not $Value.type -and -not $Value.id)
        {
            throw [System.ArgumentException]::new("The value is not a Notion block: the property 'type' is missing.")
        }

        # Only a block from Notion has an id. It is kept as unsupported if it cannot be read, so that one block
        # does not make the whole page unreadable. Without an id it is input of the caller, whose mistakes must show.
        if (-not $Value.id -and @($Value.children).Where({ $null -ne $_ }).Count -gt 0)
        {
            throw [System.ArgumentException]::new("The children of the block belong into the field '$($Value.type)', not beside it.")
        }
        $block = $null
        $class = [notion_block]::GetBlockClass($Value.type)
        if ($class)
        {
            try
            {
                # @{ type = "divider" } is a whole block, but content in a wrong field would be lost
                $kind = [string]$Value.type
                if ($null -eq $Value.$kind)
                {
                    Assert-NotionField -Value $Value -Name $kind -Known "object", "parent", "children", "has_children", "created_time", "created_by", "last_edited_time", "last_edited_by", "archived", "in_trash", "request_id"
                }
                [notion_block]::AssertContent($kind, $Value.$kind, [bool]$Value.id)
                $block = $class::ConvertFromObject($Value)
                if ($Value.id -and $null -ne $Value.$kind)
                {
                    $block.SetNotGiven($Value.$kind)
                }
                if (-not $Value.id)
                {
                    Write-NotionIgnoredFieldWarning -Value $Value.$kind -Result $block.$kind -Name $kind
                }
            }
            catch
            {
                if (-not $Value.id)
                {
                    throw
                }
                Write-Verbose "Block '$($Value.id)' of type '$($Value.type)' could not be read: $($_.Exception.Message)"
            }
        }
        if ($null -eq $block)
        {
            if (-not $Value.id)
            {
                throw [System.ArgumentException]::new("Unknown block type '$($Value.type)'.")
            }
            $block = [notion_unsupported_block]::ConvertFromObject($Value)
        }
        $block.SetCommonProperties($Value)
        return $block
    }
}

class notion_unsupported_block : notion_block
# https://developers.notion.com/reference/block#unsupported
# Stands for every block this module (or the API) has no class for. Nothing is lost: raw holds the original object.
{
    [notion_blocktype] $type = "unsupported"
    [string] $original_type
    [object] $raw

    notion_unsupported_block()
    {
    }

    static [notion_unsupported_block] ConvertFromObject($Value)
    {
        $unsupported_obj = [notion_unsupported_block]::new()
        $unsupported_obj.original_type = $Value.type
        $unsupported_obj.raw = $Value
        return $unsupported_obj
    }
}
