


class notion_file : notion_icon
# https://developers.notion.com/reference/file-object
# https://developers.notion.com/reference/block#file
{
    [notion_filetype]$type
    #caption and name are only used in block/file
    [rich_text[]] $caption = @()
    [string] $name


    notion_file([notion_filetype]$type)
    {
        $this.type = $type
    }

    notion_file([notion_filetype]$type, [string]$name)
    {
        $this.type = $type
        $this.name = $name
    }


    notion_file([notion_filetype]$type, [string]$name, $caption)
    {
        Write-Verbose "[notion_file]::new($type, $name, $($caption | ConvertTo-Json))"
        $this.type = $type
        $this.name = $name
        $this.caption = [rich_text]::ConvertFromObjects($caption)
    }

    static [notion_file] Create([notion_filetype] $type, [string] $name, $caption, [string] $url, $expiry_time)
    {
        switch ($type)
        {
            "file"
            {
                return [notion_hosted_file]::new($name, $caption, $url, $expiry_time)
            }
            "external"
            {
                return [notion_external_file]::new($name, $caption, $url)
            }
        }
        throw [System.ArgumentException]::new("A file of the type '$type' is not made from a URL. Use Send-NotionFile to upload one.")
    }


    static [notion_file] ConvertFromObject($Value)
    {
        if ($null -eq $Value)
        {
            return $null
        }
        if ($Value -is [notion_file])
        {
            return $Value
        }
        $fileObject = $null
        switch ($Value.type)
        {
            "file"
            {
                $fileObject = [notion_hosted_file]::ConvertFromObject($Value)
            }
            "external"
            {
                $fileObject = [notion_external_file]::ConvertFromObject($Value)
            }
            "file_upload"
            {
                $fileObject = [notion_uploaded_file]::ConvertFromObject($Value)
            }
            default
            {
                throw [System.ArgumentException]::new("Invalid file type: '$($Value.type)'. Supported types are 'file', 'external' and 'file_upload'.")
            }
        }
        $fileObject.type = $Value.type
        if ($Value.caption)
        {
            $fileObject.caption = [rich_text]::ConvertFromObjects($Value.caption)
        }
        $fileObject.name = $Value.name
        return $fileObject
    }

    # The file the way Notion takes it in a block or a file property: with name and caption if they
    # are set, and without the read-only expiry time.
    [object] ToRequest()
    {
        $request = $this.ToIconRequest()
        foreach ($field in "name", "caption")
        {
            if ($this.$field)
            {
                $request | Add-Member -MemberType NoteProperty -Name $field -Value $this.$field
            }
        }
        return $request
    }

    # The file as an icon or a cover, which have neither name nor caption.
    [object] ToIconRequest()
    {
        $key = [string] $this.type
        $value = if ($key -eq "file_upload") { @{ id = $this.file_upload.id } } else { @{ url = $this.$key.url } }
        return [PSCustomObject]@{ type = $key; $key = [PSCustomObject] $value }
    }
}
