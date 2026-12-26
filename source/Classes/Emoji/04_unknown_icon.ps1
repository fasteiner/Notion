class notion_unknown_icon : notion_icon
# Keeps an icon of a type this module does not know, so that it is not lost when reading.
{
    [string]$type
    # the unchanged answer of Notion
    [object]$raw

    notion_unknown_icon($Value)
    {
        $this.type = $Value.type
        $this.raw = $Value
    }

    [object] ToRequest()
    {
        # unknown parts are left out when writing
        return $null
    }
}
