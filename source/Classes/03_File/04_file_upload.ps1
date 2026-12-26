class notion_file_upload
# https://developers.notion.com/reference/file-upload
{
    [string] $object = "file_upload"
    [string] $id
    # pending, uploaded, expired or failed
    [string] $status
    [string] $filename
    [string] $content_type
    [System.Nullable[long]] $content_length
    [string] $created_time
    # An upload that is not attached to anything is deleted at this time
    [string] $expiry_time

    static [notion_file_upload] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_file_upload])
        {
            return $Value
        }
        $upload = [notion_file_upload]::new()
        foreach ($name in "id", "status", "filename", "content_type", "content_length")
        {
            $upload.$name = $Value.$name
        }
        foreach ($name in "created_time", "expiry_time")
        {
            if ($Value.$name)
            {
                $upload.$name = ConvertTo-NotionFormattedDateTime -InputDate $Value.$name -fieldName $name
            }
        }
        return $upload
    }
}

class notion_uploaded_file_structure
{
    [string] $id

    notion_uploaded_file_structure([string] $id)
    {
        $this.id = $id
    }
}

class notion_uploaded_file : notion_file
# https://developers.notion.com/reference/file-object#file-uploads
# A file that was uploaded with the API, to be attached to a block, a property, an icon or a cover
{
    [notion_uploaded_file_structure] $file_upload

    notion_uploaded_file([string] $id) : base("file_upload")
    {
        if (-not $id)
        {
            throw [System.ArgumentException]::new("An uploaded file needs the id of its upload.")
        }
        $this.file_upload = [notion_uploaded_file_structure]::new($id)
    }

    static [notion_uploaded_file] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_uploaded_file])
        {
            return $Value
        }
        # the file object holds the id in file_upload, the upload itself has it directly
        return [notion_uploaded_file]::new($Value.file_upload.id ?? $Value.id)
    }

    # The id, so that the file can be passed to a command that asks for the id of an upload
    [string] ToString()
    {
        return $this.file_upload.id
    }
}
