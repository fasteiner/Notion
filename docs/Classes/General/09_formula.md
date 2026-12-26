# PageProperty: Formula

[API Reference](https://developers.notion.com/reference/page-property-values#formula)

```mermaid
classDiagram
    class notion_formula {
        [notion_formula_type] $type
        ConvertFromObject()
    }

    class notion_formula_boolean {
        [Nullable[bool]] $boolean
        ConvertFromObject()
    }

    class notion_formula_date {
        [notion_date_page_property_structure] $date
        ConvertFromObject()
    }

    class notion_formula_number {
        [Nullable[double]] $number
        ConvertFromObject()
    }

    class notion_formula_string {
        [string] $string
        ConvertFromObject()
    }

    class notion_formula_unsupported {
        [object] $unsupported
        ConvertFromObject()
    }
    `notion_formula` --|> `notion_formula_boolean`:inherits
    `notion_formula` --|> `notion_formula_date`:inherits
    `notion_formula` --|> `notion_formula_number`:inherits
    `notion_formula` --|> `notion_formula_string`:inherits
    `notion_formula` --|> `notion_formula_unsupported`:inherits
```
