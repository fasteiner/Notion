class notion_icon
{
    # https://developers.notion.com/reference/page-property-values#icon
    # https://developers.notion.com/reference/database

    static [notion_icon] Create($Value)
    {
        if ($null -eq $Value)
        {
            return $null
        }
        if ($Value -is [notion_icon])
        {
            return $Value
        }
        if ($Value -is [string])
        {
            #check if the string is a URL or an emoji
            if ($Value -match '^(https?://)')
            {
                # it's a URL, so we assume it's an external file
                return [notion_external_file]::new($Value)
            }
            else
            {
                return [notion_emoji]::new($Value)
            }
        }
        return [notion_icon]::ConvertFromObject($Value)
    }

    static [notion_icon] Create ($url, $ExpiryTime)
    {
        if ($url -and $ExpiryTime)
        {
            return [notion_hosted_file]::new($url, $ExpiryTime)
        }
        elseif ($url)
        {
            return [notion_external_file]::new($url)
        }
        else
        {
            throw [System.ArgumentException]::new("Provide a URL, or a URL and an expiry time, to create an icon.")
        }
    }

    static [notion_icon] ConvertFromObject($Value)
    {
        if ($null -eq $Value)
        {
            return $null
        }
        if ($Value -is [notion_icon])
        {
            return $Value
        }
        $icon_obj = $null
        if ($value -is [string])
        {
            if ($value -match '^(https?://)')
            {
                # it's a URL, so we assume it's an external file
                return [notion_external_file]::new($Value)
            }
            else
            {
                return [notion_emoji]::new($Value)
            }
        }

        # without a type the content tells what it is, e.g. @{ emoji = "💡" }
        $icon_type = $Value.type
        if (-not $icon_type)
        {
            $icon_type = @("emoji", "custom_emoji", "icon", "external", "file", "file_upload").Where({ $Value.$_ }, "First")[0]
            if (-not $icon_type)
            {
                throw [System.ArgumentException]::new("This is no icon. Use an emoji, a URL, New-NotionIcon, Get-NotionCustomEmoji or an object of the Notion API.")
            }
            # the file classes read the type from the object; the one of the caller is not changed
            $Value = [pscustomobject]@{
                type       = $icon_type
                $icon_type = $Value.$icon_type
            }
        }

        switch ($icon_type)
        {
            # not supported according to the documentation, but it is returned by the API
            "file"
            {
                $icon_obj = [notion_hosted_file]::ConvertFromObject($Value)
            }
            "external"
            {
                $icon_obj = [notion_external_file]::ConvertFromObject($Value)
            }
            "file_upload"
            {
                $icon_obj = [notion_uploaded_file]::ConvertFromObject($Value)
            }
            "emoji"
            {
                $icon_obj = [notion_emoji]::new($Value.emoji) 
            }
            "custom_emoji"
            {
                $icon_obj = [notion_custom_emoji]::ConvertFromObject($Value)
            }
            "icon"
            {
                $icon_obj = [notion_native_icon]::ConvertFromObject($Value)
            }
            default
            {
                $icon_obj = [notion_unsupported_icon]::new($Value)
            }
        }
        return $icon_obj
    }

    # The icon the way Notion takes it in a request.
    [object] ToRequest()
    {
        return $this
    }

    # The same for a file, which has more fields in a block than as an icon.
    [object] ToIconRequest()
    {
        return $this.ToRequest()
    }
}
