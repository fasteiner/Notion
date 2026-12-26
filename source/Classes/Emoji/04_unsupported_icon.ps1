class notion_unsupported_icon : notion_icon
# Keeps an icon of a type this module does not know, so that it is not lost when reading.
{
    [string]$type = "unsupported"
    # the type as Notion calls it
    [string]$original_type
    # the unchanged answer of Notion
    [object]$raw

    notion_unsupported_icon($Value)
    {
        $this.original_type = $Value.type
        $this.raw = $Value
    }

    [object] ToRequest()
    {
        # unknown parts are left out when writing
        return $null
    }
}
