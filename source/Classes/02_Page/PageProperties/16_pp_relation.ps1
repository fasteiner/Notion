class notion_relation_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#relation
{
    [bool] $has_more        # If a relation has more than 25 references, then the has_more value for the relation in the response object is true. If a relation doesn’t exceed the limit, then has_more is false.
    [notion_page_reference[]] $relation


    # The pages to relate to, as ids or as objects with an id
    notion_relation_page_property($relation) : base("relation")
    {
        $this.relation = @(foreach ($item in $relation) { [notion_page_reference]::ConvertFromObject($item) })
    }

    notion_relation_page_property($relation, $has_more) : base("relation")
    {
        $this.has_more = $has_more
        $this.relation = @(foreach ($item in $relation) { [notion_page_reference]::ConvertFromObject($item) })
    }

    #TODO: Limit to max 100 releations
    # https://developers.notion.com/reference/request-limits#limits-for-property-values

    # The API returns at most 25 pages here. Sending an incomplete list would remove the others.
    [bool] CanWrite()
    {
        return -not $this.has_more -and $this.FitsRequest($this.relation)
    }

    [hashtable] ToRequest()
    {
        return @{ relation = @(foreach ($page in $this.relation) { @{ id = $page.id } }) }
    }

    static [notion_relation_page_property] ConvertFromObject($Value)
    {
        return [notion_relation_page_property]::new($Value.relation, $Value.has_more)
    }
}
