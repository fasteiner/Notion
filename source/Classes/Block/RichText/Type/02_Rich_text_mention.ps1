class rich_text_mention_base
# Base class of the mention targets.
# Naming rule: the mention type "page" belongs to the class rich_text_mention_page.
{
    [rich_text_mention_type] $type

    rich_text_mention_base()
    {
    }

    rich_text_mention_base([rich_text_mention_type] $type)
    {
        $this.type = $type
    }

    # The class of a mention type by its name. $null: there is no such class.
    hidden static [type] GetMentionClass([string] $typeName)
    {
        if ($typeName -cnotmatch '^[a-z0-9_]+$')
        {
            return $null
        }
        $class = "rich_text_mention_$typeName" -as [type]
        return $class -and $class.IsSubclassOf([rich_text_mention_base]) ? $class : $null
    }

    # Expects the mention object: { "type": "page", "page": { "id": "..." } }
    static [rich_text_mention_base] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [rich_text_mention_base])
        {
            return $Value
        }
        $typeName = [string]$Value.type
        if (-not $typeName)
        {
            # The type can be left out, the name of the target tells what it is
            $names = @($Value -is [System.Collections.IDictionary] ? $Value.get_Keys() : $Value.PSObject.Properties.Name)
            if ($names.Count -ne 1 -or $null -eq [rich_text_mention_base]::GetMentionClass($names[0]))
            {
                throw [System.ArgumentException]::new("The value is not a mention: the property 'type' is missing, and there is not exactly one known target, such as page or user.")
            }
            $typeName = $names[0]
        }
        $class = [rich_text_mention_base]::GetMentionClass($typeName)
        if ($class)
        {
            return $class::ConvertFromObject($Value.$typeName)
        }
        return [rich_text_mention_unsupported]::new($typeName, $Value)
    }

    # The address of a mention that is a link
    hidden [string] GetUrl()
    {
        return $null
    }

    # The content the API accepts in a request, e.g. { "id": "..." } for a page.
    # $null: the API only returns this type (link_preview, link_mention) or the type is unknown.
    hidden [PSCustomObject] GetRequestContent()
    {
        return $null
    }
}

class rich_text_mention_unsupported : rich_text_mention_base
# Stands for a mention type this module has no class for. Nothing is lost: raw holds the original mention object.
{
    [string] $original_type
    [object] $raw

    rich_text_mention_unsupported([string] $original_type, $raw) : base("unsupported")
    {
        $this.original_type = $original_type
        $this.raw = $raw
    }
}

class rich_text_mention : rich_text
# https://developers.notion.com/reference/rich-text#mention
{
    [rich_text_mention_base] $mention

    rich_text_mention() : base("mention")
    {
    }

    # [rich_text_mention]::new([rich_text_mention_page]::new($pageId))
    rich_text_mention($mention) : base("mention")
    {
        $this.mention = [rich_text_mention_base]::ConvertFromObject($mention)
    }

    static [rich_text_mention] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [rich_text_mention])
        {
            return $Value
        }
        $rich_text = [rich_text_mention]::new($Value.mention)
        $rich_text.plain_text = $Value.plain_text
        $rich_text.href = $Value.href
        return $rich_text
    }

    hidden [PSCustomObject] GetRequestContent()
    {
        $content = $this.mention ? $this.mention.GetRequestContent() : $null
        if ($null -eq $content)
        {
            # Not accepted by the API: send the visible text with its link instead of losing it
            $url = $this.href ? $this.href : $(if ($this.mention) { $this.mention.GetUrl() })
            return [rich_text]::NewTextRequest(($this.plain_text ? $this.plain_text : $url), $url)
        }
        $typeName = [string]$this.mention.type
        return [PSCustomObject]@{
            type    = "mention"
            mention = [PSCustomObject]@{
                type      = $typeName
                $typeName = $content
            }
        }
    }
}
