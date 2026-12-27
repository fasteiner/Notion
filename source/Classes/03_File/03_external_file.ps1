class notion_external_file_structure
# https://developers.notion.com/reference/file-object#external-files
{
    [string] $url

    # [notion_external_file]::new("http://..")
    notion_external_file_structure([string]$url)
    {
        $this.url = $url
    }

    static [notion_external_file_structure] ConvertFromObject($Value)
    {        
        return [notion_external_file_structure]::new($Value.url)
    }
}

class notion_external_file : notion_file
{
    [notion_external_file_structure] $external

    notion_external_file():base("external")
    {
    }

    notion_external_file([string]$url):base("external")
    {
        $this.external = [notion_external_file_structure]::new($url)
    }

    notion_external_file([string]$name, $url):base("external", $name)
    {
        $this.external = [notion_external_file_structure]::new($url)
    }

    notion_external_file([string]$name, $caption, [string]$url):base("external", $name, $caption)
    {
        $this.external = [notion_external_file_structure]::new($url)
    }


    static [notion_external_file] ConvertFromObject($Value)
    {
        if (!$value)
        {
            return $null
        }
        if ($Value -is [notion_external_file])
        {
            return $Value
        }
        if ($value -is [string])
        {
            return [notion_external_file]::new($Value)
        }
        if (-not $value.external)
        {
            throw [System.ArgumentException]::new("The value has no property 'external' and cannot become an external file.")
        }
        $notionFileOb = [notion_external_file]::new()
        $notionFileOb.external = [notion_external_file_structure]::ConvertFromObject($Value.external)
        $notionFileOb.type = $Value.type
        $notionFileOb.caption = [rich_text]::ConvertFromObjects($Value.caption)
        $notionFileOb.name = $Value.name
        return $notionFileOb
    }
}
