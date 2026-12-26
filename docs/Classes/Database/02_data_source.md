# Data source

[API Reference](https://developers.notion.com/reference/data-source)

```mermaid
classDiagram
    class notion_data_source {
        [string] $object
        [string] $id
        [rich_text[]] $title
        [rich_text[]] $description
        [notion_icon] $icon
        [notion_file] $cover
        [notion_databaseproperties] $properties
        [notion_parent] $parent
        [notion_parent] $database_parent
        [string] $created_time
        [notion_user] $created_by
        [string] $last_edited_time
        [notion_user] $last_edited_by
        [bool] $archived
        [bool] $in_trash
        [bool] $is_inline
        [string] $url
        [string] $public_url
        [string] $database_type
        [object] $sync_metadata
        ConvertFromObject()
    }
```

A database contains one or more data sources. A data source has the columns and the pages. `$properties` are the same classes
as in a [notion_database](./01_Database.md), `$parent` is the database and `$database_parent` the parent of the database.

Notion returns data sources only with the API version `2025-09-03` or newer. See [Data sources](../../data-sources.md).
