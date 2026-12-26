# Block: Tab

[API Reference](https://developers.notion.com/reference/block#tab)

```mermaid
classDiagram
    class tab_structure {
        [notion_paragraph_block[]] $children = @()
        addTab()
        ConvertFromObject()
    }
    class notion_tab_block {
        [notion_blocktype] $type = "tab"
        [tab_structure] $tab
        addTab()
        CanBeCreated()
        ConvertFromObject()
    }
    `notion_paragraph_block` <.. `tab_structure`:uses
    `tab_structure` <.. `notion_tab_block`:uses
    `notion_block` --|> `notion_tab_block`:inherits
```

Content in several tabs, made with `New-NotionTabBlock` and `New-NotionTab`. Each tab is a paragraph block: its text is the label, its icon the icon of the tab, and its children are the content.

Notion refuses a tab block without a tab. When a page is read, the tabs are the children of the block.

## Related Classes

- [notion_block](./04_Block.md)
- [Paragraph](./23_Paragraph.md)
