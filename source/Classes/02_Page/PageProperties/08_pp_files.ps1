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
            # a file in a property has a name, but the API refuses a caption
            files = @(foreach ($file in $this.files) { $file.ToRequest() | Select-Object -Property * -ExcludeProperty caption })
        }
    }

    static [notion_files_page_property] ConvertFromObject($Value)
    {
        return [notion_files_page_property]::new($Value.files)
    }
}
