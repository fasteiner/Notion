# Template

[API Reference](https://developers.notion.com/reference/list-data-source-templates)

```mermaid
classDiagram
    class notion_template {
        [string] $id
        [string] $name
        [bool] $is_default
        ConvertFromObject()
    }
```

`Get-NotionTemplate` returns the templates of a data source. `New-NotionPage` and `Update-NotionPage` take one as `-Template`.
