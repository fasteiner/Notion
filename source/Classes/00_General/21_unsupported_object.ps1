class notion_unsupported_object
# Keeps an answer of Notion that has no class here or cannot be read, so that it is not lost.
{
    [string]$object = "unsupported"
    [string]$type = "unsupported"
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

    # Returns the class for an object type, or $null if there is none.
    # Naming rule: object "file_upload" -> class notion_file_upload, with a property "object" of its own.
    # A new object type only needs a class that follows this rule.
    static [type] GetObjectClass([string]$object)
    {
        if ($object -eq "property_item")
        {
            return [PagePropertiesBase]
        }
        if ($object -cnotmatch '^[a-z0-9_]+$')
        {
            return $null
        }
        $class = "notion_$object" -as [type]
        if (($null -eq $class) -or ($class -eq [notion_unsupported_object]) -or
            ($null -eq $class.GetProperty("object")) -or ($class.GetMethods().Name -notcontains "ConvertFromObject"))
        {
            return $null
        }
        return $class
    }
}
