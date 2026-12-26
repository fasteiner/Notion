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
                return [rich_text_text]::new($annotations, $content, $href)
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

    # Supports **bold**, *italic*, `code`, [text](url), $$equation$$, \(equation\) and @<user id>.
    # Everything else stays text, no character is lost.
    static [rich_text[]] ConvertFromMarkdown([string] $markdownInput)
    {
        $resultList = @()
        $pattern = @(
            '\$\$(?<equation>.+?)\$\$'
            '\\\((?<equation>.+?)\\\)'
            '\*\*(?<bold>.+?)\*\*'
            '\*(?<italic>.+?)\*'
            '`(?<code>.+?)`'
            '\[(?<text>[^\]]+)\]\((?<url>[^)]+)\)'
            '@(?<user>[0-9a-fA-F]{8}-?(?:[0-9a-fA-F]{4}-?){3}[0-9a-fA-F]{12})(?![0-9a-zA-Z])'
            '(?<plain>[^*`@$\[\\]+|[\s\S])'
        ) -join '|'
        $plainText = ""
        foreach ($match in [regex]::Matches($markdownInput, $pattern))
        {
            $groups = $match.Groups
            if ($groups["plain"].Success)
            {
                $plainText += $groups["plain"].Value
                continue
            }
            if ($plainText)
            {
                $resultList += [rich_text_text]::new($plainText, [notion_annotation]::new())
                $plainText = ""
            }
            if ($groups["equation"].Success)
            {
                $resultList += [rich_text_equation]::new($groups["equation"].Value)
            }
            elseif ($groups["user"].Success)
            {
                $mention = [rich_text_mention]::new([rich_text_mention_user]::new($groups["user"].Value))
                $mention.plain_text = $match.Value
                $resultList += $mention
            }
            elseif ($groups["url"].Success)
            {
                $resultList += [rich_text_text]::new($groups["text"].Value, [notion_annotation]::new(), $groups["url"].Value)
            }
            else
            {
                $style = @("bold", "italic", "code").Where({ $groups[$_].Success })[0]
                $annotation = [notion_annotation]::new()
                $annotation.$style = $true
                $resultList += [rich_text_text]::new($groups[$style].Value, $annotation)
            }
        }
        if ($plainText)
        {
            $resultList += [rich_text_text]::new($plainText, [notion_annotation]::new())
        }
        return $resultList
    }

    # Converts one or more values. $null and empty strings are left out.
    static [rich_text[]] ConvertFromObjects([object] $Value)
    {
        $output = @(
            foreach ($item in $Value)
            {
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
        if ([string]::IsNullOrEmpty($Value.type))
        {
            throw [System.ArgumentException]::new("The value is not a rich text object: the property 'type' is missing.")
        }
        $rich_text = switch ([string]$Value.type)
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
                throw [System.ArgumentException]::new("Unknown rich text type '$($Value.type)'. Known types: text, mention, equation.")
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
            # Nothing the API accepts, e.g. the preview of a link: send the visible text instead of losing it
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
