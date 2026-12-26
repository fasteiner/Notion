class link_to_page_structure
{
    [notion_link_to_page_type] $type
    # Only the id that belongs to the type is set
    [string] $page_id
    [string] $database_id
    [string] $comment_id

    link_to_page_structure()
    {
    }

    link_to_page_structure([notion_link_to_page_type] $type, [string] $id)
    {
        $this.type = $type
        $this."$type" = $id
    }

    static [link_to_page_structure] ConvertFromObject($Value)
    {
        return [link_to_page_structure]::new($Value.type, $Value."$($Value.type)")
    }
}

class notion_link_to_page_block : notion_block
# https://developers.notion.com/reference/patch-block-children
{
    [notion_blocktype] $type = "link_to_page"
    [link_to_page_structure] $link_to_page

    notion_link_to_page_block()
    {
    }

    # [notion_link_to_page_block]::new("page_id", "8d7dbc6b-5c55-4589-826c-1352450db04e")
    notion_link_to_page_block([notion_link_to_page_type] $type, [string] $id)
    {
        $this.link_to_page = [link_to_page_structure]::new($type, $id)
    }

    static [notion_link_to_page_block] ConvertFromObject($Value)
    {
        if ($Value -is [notion_link_to_page_block])
        {
            return $Value
        }
        $link_obj = [notion_link_to_page_block]::new()
        $link_obj.link_to_page = [link_to_page_structure]::ConvertFromObject($Value.link_to_page)
        return $link_obj
    }
}
