class notion_page_markdown
# https://developers.notion.com/reference/retrieve-page-markdown
{
    [string] $object = "page_markdown"
    # The id of the page or of the block that was read
    [string] $id
    [string] $markdown
    # Notion left out blocks: the page is too large, or the integration has no access to them
    [bool] $truncated
    [string[]] $unknown_block_ids = @()
    # What Notion changed or ignored in an update
    [object[]] $warnings = @()

    notion_page_markdown()
    {
    }

    notion_page_markdown([string] $id, [string] $markdown)
    {
        $this.id = $id
        $this.markdown = $markdown
    }

    static [notion_page_markdown] ConvertFromObject($Value)
    {
        if ($null -eq $Value)
        {
            return $null
        }
        if ($Value -is [notion_page_markdown])
        {
            return $Value
        }
        $result = [notion_page_markdown]::new($Value.id, $Value.markdown)
        $result.truncated = [bool] $Value.truncated
        $result.unknown_block_ids = @($Value.unknown_block_ids | Where-Object { $_ })
        $result.warnings = @($Value.warnings | Where-Object { $_ })
        return $result
    }

    [string] ToString()
    {
        return $this.markdown
    }
}
