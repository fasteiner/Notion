class rich_text_mention_database_structure
{
    [string] $id = ""

    rich_text_mention_database_structure()
    {
    }

    rich_text_mention_database_structure([string] $id)
    {
        $this.id = $id
    }

    static [rich_text_mention_database_structure] ConvertFromObject($Value)
    {
        return [rich_text_mention_database_structure]::new($Value.id)
    }
}

class rich_text_mention_database : rich_text_mention_base
# https://developers.notion.com/reference/rich-text#mention
{
    [rich_text_mention_database_structure] $database

    rich_text_mention_database() : base("database")
    {
    }

    rich_text_mention_database([rich_text_mention_database_structure] $database) : base("database")
    {
        $this.database = $database
    }

    rich_text_mention_database([string] $id) : base("database")
    {
        $this.database = [rich_text_mention_database_structure]::new($id)
    }

    # Expects the content of the mention: { "id": "..." }
    static [rich_text_mention_database] ConvertFromObject($Value)
    {
        return [rich_text_mention_database]::new([rich_text_mention_database_structure]::ConvertFromObject($Value))
    }

    hidden [PSCustomObject] GetRequestContent()
    {
        return [PSCustomObject]@{ id = $this.database.id }
    }
}
