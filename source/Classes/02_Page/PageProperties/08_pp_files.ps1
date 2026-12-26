class notion_files_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#files
{
    [notion_file[]] $files

    notion_files_page_property([array]$files) : base("files")
    {
        $this.files = @(foreach ($file in $files) { [notion_file]::ConvertFromObject($file) })
    }

    [bool] CanWrite()
    {
        return $this.FitsRequest($this.files)
    }

    [hashtable] ToRequest()
    {
        return @{
            files = @(foreach ($file in $this.files)
                {
                    $kind = [string]$file.type
                    $request = @{ type = $kind; $kind = @{ url = $file.$kind.url } }
                    if ($file.name)
                    {
                        $request.name = $file.name
                    }
                    $request
                })
        }
    }

    static [notion_files_page_property] ConvertFromObject($Value)
    {
        return [notion_files_page_property]::new($Value.files)
    }
}
