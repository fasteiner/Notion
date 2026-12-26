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


    notion_block()
    {
    }

    # Block with array of children
    # [notion_block]::new(@($block1,$block2))
    notion_block([array] $children)
    {
        #$this.id = [guid]::NewGuid().ToString()
        $this.children = $children
        if ($children.count -gt 0)
        {
            $this.has_children = $true
        }
    }
    # Block with array of children and parent id
    # [notion_block]::new(@($block1,$block2), $parent)
    notion_block([array] $children, [string] $parent)
    {
        #$this.id = [guid]::NewGuid().ToString()
        $this.children = $children
        $this.parent = @{
            "type"     = "block_id"
            "block_id" = $parent
        }
        if ($children.count -gt 0)
        {
            $this.has_children = $true
        }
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
        $block = $null
        $class = [notion_block]::GetBlockClass($Value.type)
        if ($class)
        {
            try
            {
                $block = $class::ConvertFromObject($Value)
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
