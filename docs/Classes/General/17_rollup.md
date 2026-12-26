# Rollup

[API Reference](https://developers.notion.com/reference/page-property-values#rollup)

```mermaid
classDiagram
    class notion_rollup{
        [notion_rollup_function_type] $function
        [notion_rollup_type] $type
        Create()
        ConvertFromObject()
    }

    class notion_rollup_array {
        [PagePropertiesBase[]] $array
        ConvertFromObject()
    }

    class notion_rollup_date {
        [notion_date_page_property_structure] $date
        ConvertFromObject()
    }

    class notion_rollup_incomplete {
        [object] $incomplete
        ConvertFromObject()
    }

    class notion_rollup_number {
        [Nullable[double]] $number
        ConvertFromObject()
    }

    class notion_rollup_unsupported {
        [object] $unsupported
        [PagePropertiesBase[]] $array
        ConvertFromObject()
    }
    `notion_rollup` --|> `notion_rollup_array`:inherits
    `notion_rollup` --|> `notion_rollup_date`:inherits
    `notion_rollup` --|> `notion_rollup_incomplete`:inherits
    `notion_rollup` --|> `notion_rollup_number`:inherits
    `notion_rollup` --|> `notion_rollup_unsupported`:inherits
```

## Remarks

This is the result of a rollup on a page. Its definition in the database is a
[notion_rollup_database_property](../Database/DatabaseProperties/18_dp_rollup.md).

- `$number` and `$date` are `$null` if there is no result.
- `$array` holds page properties without an id, for example `$rollup.array[0].number`.
- `notion_rollup_unsupported`: Notion did not calculate the result. `Get-NotionPageProperty` then returns the values of the
  related pages in `$array`.
- `notion_rollup_incomplete`: there are more pages to read. `Get-NotionPageProperty` reads all of them.

```powershell
[notion_rollup]::Create("number", "sum", 13.5)
```

## Related Classes

- [notion_rollup_page_property](../Page/PageProperties/17_pp_rollup.md)
- [notion_date_page_property_structure](../Page/PageProperties/05_pp_date.md)
