class notion_unsupported_database_property : DatabasePropertiesBase
# A database property that this module does not know yet or could not convert. It is for reading only:
# the API refuses it when it is sent back.
{
    # the type as the API names it
    [string] $original_type
    # the property as the API sent it
    [object] $raw

    notion_unsupported_database_property($raw) : base("unsupported")
    {
        $this.id = $raw.id
        $this.name = $raw.name
        $this.original_type = $raw.type
        $this.raw = $raw
    }

    static [notion_unsupported_database_property] ConvertFromObject($Value)
    {
        return [notion_unsupported_database_property]::new($Value)
    }
}
