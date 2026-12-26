# Page: Markdown

[API Reference](https://developers.notion.com/reference/retrieve-page-markdown)

```mermaid
classDiagram
    class notion_page_markdown {
        [string] $object = "page_markdown"
        [string] $id
        [string] $markdown
        [bool] $truncated
        [string[]] $unknown_block_ids = @()
        [object[]] $warnings = @()
        ConvertFromObject()
        ToString()
    }
```

The content of a page or a block as Markdown, returned by `Get-NotionPageMarkdown`. As a text it is just the Markdown.

- `truncated`: Notion left out blocks, because the page is too large or the integration has no access to them. `unknown_block_ids` names them.
- `warnings`: what Notion changed or ignored in an update.

## Related Classes

- [notion_page](./01_page.md)
