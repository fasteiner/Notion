class notion_unsupported_object
# Keeps an object of a type this module does not know, so that it is not lost when reading.
{
    [string]$object = "unsupported"
    # the type of the object as Notion calls it
    [string]$original_type
    [string]$id
    # the unchanged answer of Notion
    [object]$raw

    notion_unsupported_object($Value)
    {
        $this.original_type = $Value.object
        $this.id = $Value.id
        $this.raw = $Value
    }
}
