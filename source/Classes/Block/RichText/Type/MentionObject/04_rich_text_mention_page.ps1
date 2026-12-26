class rich_text_mention_page_structure
{
    [string] $id = ""

    rich_text_mention_page_structure()
    {
    }

    rich_text_mention_page_structure([string] $id)
    {
        $this.id = $id
    }

    static [rich_text_mention_page_structure] ConvertFromObject($Value)
    {
        return [rich_text_mention_page_structure]::new($Value.id)
    }
}

class rich_text_mention_page : rich_text_mention_base
# https://developers.notion.com/reference/rich-text#mention
{
    [rich_text_mention_page_structure] $page

    rich_text_mention_page() : base("page")
    {
    }

    rich_text_mention_page([rich_text_mention_page_structure] $page) : base("page")
    {
        $this.page = $page
    }

    rich_text_mention_page([string] $id) : base("page")
    {
        $this.page = [rich_text_mention_page_structure]::new($id)
    }

    # Expects the content of the mention: { "id": "..." }
    static [rich_text_mention_page] ConvertFromObject($Value)
    {
        return [rich_text_mention_page]::new([rich_text_mention_page_structure]::ConvertFromObject($Value))
    }

    hidden [PSCustomObject] GetRequestContent()
    {
        return [PSCustomObject]@{ id = $this.page.id }
    }
}
