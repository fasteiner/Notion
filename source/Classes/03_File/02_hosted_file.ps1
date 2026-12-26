class notion_hosted_file_structure
# https://developers.notion.com/reference/file-object#notion-hosted-files
{
    [string]$url
    [string]$expiry_time

    notion_hosted_file_structure()
    {
    }

    notion_hosted_file_structure([string]$url, $expiry_time)
    {
        $this.url = $url
        if ($expiry_time)
        {
            $this.expiry_time = ConvertTo-NotionFormattedDateTime -InputDate $expiry_time -fieldName "expiry_time"
        }
    }

    notion_hosted_file_structure([System.Object]$Value)
    {
        $this.url = $Value.url
        $this.expiry_time = ConvertTo-NotionFormattedDateTime -InputDate $Value.expiry_time -fieldName "expiry_time"
    }

    static [notion_hosted_file_structure] ConvertFromObject($Value)
    {
        if ($Value -is [notion_hosted_file_structure])
        {
            return $Value
        }
        return [notion_hosted_file_structure]::new($Value.url, $Value.expiry_time)
    }
}

class notion_hosted_file : notion_file
{
    [notion_hosted_file_structure]$file
    [rich_text[]]$caption

    notion_hosted_file():base("file")
    {
    }

    notion_hosted_file([string]$url, $expiry_time):base("file", $name)
    {
        $this.file = [notion_hosted_file_structure]::new($url, $expiry_time)
    }

    notion_hosted_file([string]$name, $caption, [string]$url, $expiry_time):base("file", $name, $caption)
    {
        $this.caption = [rich_text]::ConvertFromObjects($caption)
        $this.file = [notion_hosted_file_structure]::new($url, $expiry_time)
    }

    static [notion_hosted_file] ConvertFromObject($Value)
    {
        $notion_file_obj = [notion_hosted_file]::new()
        $notion_file_obj.file = [notion_hosted_file_structure]::ConvertFromObject($Value.file)
        $notion_file_obj.type = $Value.type
        $notion_file_obj.caption = [rich_text]::ConvertFromObjects($Value.caption)
        $notion_file_obj.name = $Value.name
        return $notion_file_obj
    }
}
