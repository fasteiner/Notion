class rich_text
# https://developers.notion.com/reference/rich-text
{
    [notion_rich_text_type] $type
    # object: text / mention / equation
    [notion_annotation] $annotations
    [string] $plain_text = $null
    $href = $null

    # empty rich text object
    # [rich_text]::new()
    rich_text()
    {

    }
    rich_text([string] $type)
    {
        $this.type = [Enum]::Parse([notion_rich_text_type], $type)
    }

    rich_text([notion_rich_text_type] $type)
    {
        $this.type = $type
    }

    # rich text object with content and annotations
    # [rich_text]::new("Hallo", [notion_annotation]::new())
    #BUG ?? sollte das nicht mit test moeglich sein ??
    rich_text([notion_rich_text_type] $type, [notion_annotation] $annotations)
    {
        $this.type = $type
        $this.annotations = $annotations
    }
    rich_text([notion_rich_text_type] $type, [notion_annotation] $annotations, [string] $plain_text)
    {
        if ($plain_text.Length -gt 2000)
        {
            throw [System.ArgumentException]::new("The plain text must be 2000 characters or less.")
        }
        $this.type = $type
        $this.annotations = $annotations
        $this.plain_text = $plain_text
    }

    rich_text([notion_rich_text_type] $type, [notion_annotation] $annotations, [string] $plain_text, $href)
    {
        if ($plain_text.Length -gt 2000)
        {
            throw [System.ArgumentException]::new("The plain text must be 2000 characters or less.")
        }
        if ($href.Length -gt 2000)
        {
            throw [System.ArgumentException]::new("The href must be 2000 characters or less.")
        }
        $this.type = $type
        $this.annotations = $annotations
        $this.plain_text = $plain_text
        $this.href = $href
    }

    static [rich_text] Create([string] $type = "text", $annotations = $null, [object] $content = "", $href = $null)
    {
        if ($content -is [string] -and $content.Length -gt 2000)
        {
            throw [System.ArgumentException]::new("The content must be 2000 characters or less.")
        }
        switch ($type)
        {
            "text"
            {
                return [rich_text_text]::new($content, $annotations, $href)
            }
            "mention"
            {
                # content: a mention target, e.g. [rich_text_mention_page]::new($pageId)
                $mention = [rich_text_mention]::new($content)
                $mention.href = $href
                if ($annotations)
                {
                    $mention.annotations = $annotations
                }
                return $mention
            }
            "equation"
            {
                $equation = [rich_text_equation]::new($content)
                $equation.href = $href
                if ($annotations)
                {
                    $equation.annotations = $annotations
                }
                return $equation
            }
            default
            {
                throw [System.ArgumentException]::new("Invalid rich text type: $type")
            }
        }
        return $null
    }

    # The API accepts at most 2000 characters per rich text object
    static [string[]] SplitText([string] $text)
    {
        $limit = 2000
        $parts = [System.Collections.Generic.List[string]]::new()
        $start = 0
        while ($text.Length - $start -gt $limit)
        {
            $length = $limit
            if ([char]::IsHighSurrogate($text[$start + $length - 1]))
            {
                # Do not cut an emoji in half
                $length--
            }
            $parts.Add($text.Substring($start, $length))
            $start += $length
        }
        $parts.Add($text.Substring($start))
        return $parts.ToArray()
    }

    # The text of a number, a date or another value. It does not depend on the language of the computer,
    # so that the same script writes the same text everywhere.
    static [string] FormatValue($Value)
    {
        $culture = [cultureinfo]::InvariantCulture
        if ($Value -is [datetime] -or $Value -is [System.DateTimeOffset])
        {
            $format = $Value.TimeOfDay -eq [timespan]::Zero ? "yyyy-MM-dd" : "yyyy-MM-dd HH:mm"
            return $Value.ToString($format, $culture)
        }
        if ($Value -is [uri])
        {
            return $Value.OriginalString
        }
        # By name, because PowerShell 7.0 does not know the type
        if ($Value -is [valuetype] -and $Value.GetType().FullName -eq "System.DateOnly")
        {
            return $Value.ToString("yyyy-MM-dd", $culture)
        }
        # Not $Value.ToString($null, $culture): some types, such as [version] and [ipaddress], have it only in the interface.
        # PowerShell calls every custom object formattable as well.
        if ($Value -is [System.IFormattable] -and $Value -isnot [System.Management.Automation.PSCustomObject])
        {
            return [string]::Format($culture, "{0}", $Value)
        }
        return "$Value"
    }

    # The type of an object without one, or $null: the examples of Notion leave it out, the content tells what it is
    hidden static [string] FindType($Value)
    {
        $found = @(@("text", "mention", "equation").Where({ $null -ne $Value.$_ }))
        return $found.Count -eq 1 ? $found[0] : $null
    }

    # $true for rich text and for an object that describes one. An object that only has a field with such a name,
    # for example a text column, is none.
    static [bool] IsRichText($Value)
    {
        if ($Value -is [rich_text])
        {
            return $true
        }
        $isObject = { param ($item) $item -is [System.Collections.IDictionary] -or $item -is [System.Management.Automation.PSCustomObject] }
        if (-not (& $isObject $Value))
        {
            return $false
        }
        if ($Value.type)
        {
            return [string]$Value.type -in @("text", "mention", "equation")
        }
        $typeName = [rich_text]::FindType($Value)
        return $typeName -and (& $isObject $Value.$typeName)
    }

    # Converts one or more values. $null and empty strings are left out.
    static [rich_text[]] ConvertFromObjects([object] $Value)
    {
        $output = @(
            foreach ($item in $Value)
            {
                if ($item -is [string] -and $item.Length -gt 0)
                {
                    [rich_text]::SplitText($item).ForEach({ [rich_text_text]::new($_) })
                    continue
                }
                $richText = [rich_text]::ConvertFromObject($item)
                if ($null -ne $richText)
                {
                    $richText
                }
            }
        )
        return $output
    }

    static [rich_text] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [rich_text])
        {
            return $Value
        }
        if ($Value -is [string])
        {
            return $Value.Length -gt 0 ? [rich_text_text]::new($Value) : $null
        }
        if ($Value -is [valuetype] -or $Value -is [uri])
        {
            return [rich_text_text]::new([rich_text]::FormatValue($Value))
        }
        $typeName = [string]$Value.type
        if (-not $typeName)
        {
            $typeName = [rich_text]::FindType($Value)
            if (-not $typeName)
            {
                throw [System.ArgumentException]::new("The value is not a rich text object: the property 'type' is missing, and there is not exactly one of text, mention and equation.")
            }
        }
        # A wrong name, such as @{ type = "text"; content = "Hello" }, would send an empty text and clear what is there
        if ($typeName -in "text", "mention", "equation" -and $null -eq $Value.$typeName)
        {
            Assert-NotionField -Value $Value -Name $typeName
        }
        $field = @{ text = "content"; equation = "expression" }[$typeName]
        $content = $Value.$typeName
        if ($field -and $null -ne $content -and $content -isnot [string] -and $null -eq $content.$field)
        {
            Assert-NotionField -Value $content -Name $field
        }
        $rich_text = switch ($typeName)
        {
            "text"
            {
                [rich_text_text]::ConvertFromObject($Value)
            }
            "mention"
            {
                [rich_text_mention]::ConvertFromObject($Value)
            }
            "equation"
            {
                [rich_text_equation]::ConvertFromObject($Value)
            }
            default
            {
                throw [System.ArgumentException]::new("Unknown rich text type '$typeName'. Known types: text, mention, equation.")
            }
        }
        if ($Value.annotations)
        {
            $rich_text.annotations = [notion_annotation]::ConvertFromObject($Value.annotations)
        }
        if ($Value.plain_text)
        {
            $rich_text.plain_text = $Value.plain_text
        }
        if ($Value.href)
        {
            $rich_text.href = $Value.href
        }
        return $rich_text
    }

    # The rich text as the API expects it in a request: type, the field of the type and the annotations.
    # plain_text and href are read-only and left out.
    [PSCustomObject] ToRequest()
    {
        $request = $this.GetRequestContent()
        if ($null -eq $request)
        {
            # No content object: send the visible text
            $request = [rich_text]::NewTextRequest($this.plain_text, $this.href)
        }
        if ($this.annotations)
        {
            $request | Add-Member -MemberType NoteProperty -Name "annotations" -Value $this.annotations.ToRequest()
        }
        return $request
    }

    # Overridden by the derived classes. $null: the API does not accept the content in a request.
    hidden [PSCustomObject] GetRequestContent()
    {
        return $null
    }

    hidden static [PSCustomObject] NewTextRequest([string] $content, $url)
    {
        $text = [PSCustomObject]@{ content = $content }
        if ($url)
        {
            $text | Add-Member -MemberType NoteProperty -Name "link" -Value ([PSCustomObject]@{ url = [string]$url })
        }
        return [PSCustomObject]@{
            type = "text"
            text = $text
        }
    }
}
