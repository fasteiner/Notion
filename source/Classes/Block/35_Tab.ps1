class tab_structure
# https://developers.notion.com/reference/block#tab
{
    # Each tab is a paragraph: its text is the label, its icon the icon and its children the content.
    [notion_paragraph_block[]] $children = @()

    tab_structure()
    {
    }

    tab_structure([object[]] $tabs)
    {
        foreach ($tab in $tabs)
        {
            $this.addTab($tab)
        }
    }

    [void] addTab($tab)
    {
        $block = [notion_block]::ConvertFromObject($tab)
        if ($block -isnot [notion_paragraph_block])
        {
            throw [System.ArgumentException]::new("Only paragraph blocks can be direct children of a tab block.")
        }
        $this.children += $block
    }

    static [tab_structure] ConvertFromObject($Value)
    {
        # The API returns an empty object, the tabs are retrieved as the children of the block.
        if ($Value.children)
        {
            return [tab_structure]::new($Value.children)
        }
        return [tab_structure]::new()
    }
}

class notion_tab_block : notion_block
# https://developers.notion.com/reference/block#tab
{
    [notion_blocktype] $type = "tab"
    [tab_structure] $tab

    notion_tab_block()
    {
        $this.tab = [tab_structure]::new()
    }

    notion_tab_block([object[]] $tabs)
    {
        $this.tab = [tab_structure]::new($tabs)
    }

    [void] addTab($tab)
    {
        $this.tab.addTab($tab)
    }

    # The API rejects a tab block without tabs
    [bool] CanBeCreated()
    {
        return $this.GetChildren().Count -gt 0
    }

    static [notion_tab_block] ConvertFromObject($Value)
    {
        if ($Value -is [notion_tab_block])
        {
            return $Value
        }
        $tab_obj = [notion_tab_block]::new()
        $tab_obj.tab = [tab_structure]::ConvertFromObject($Value.tab)
        return $tab_obj
    }
}
