class notion_formula
# https://developers.notion.com/reference/page-property-values#formula
{
    [notion_formula_type] $type

    notion_formula([notion_formula_type]$type)
    {
        $this.type = $type
    }

    static [notion_formula] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_formula])
        {
            return $Value
        }
        switch ($Value.type)
        {
            "boolean" { return [notion_formula_boolean]::ConvertFromObject($Value) }
            "date" { return [notion_formula_date]::ConvertFromObject($Value) }
            "number" { return [notion_formula_number]::ConvertFromObject($Value) }
            "string" { return [notion_formula_string]::ConvertFromObject($Value) }
            "unsupported" { return [notion_formula_unsupported]::ConvertFromObject($Value) }
        }
        throw [System.ArgumentException]::new("Unknown formula type: '$($Value.type)'")
    }
}

# A formula without a result is $null in each of the classes.
class notion_formula_boolean : notion_formula
{
    [Nullable[bool]] $boolean

    notion_formula_boolean($value) : base([notion_formula_type]::boolean)
    {
        $this.boolean = $value
    }

    static [notion_formula_boolean] ConvertFromObject($Value)
    {
        return [notion_formula_boolean]::new($Value.boolean)
    }
}

class notion_formula_date : notion_formula
{
    [notion_date_page_property_structure] $date

    notion_formula_date($value) : base([notion_formula_type]::date)
    {
        $this.date = [notion_date_page_property_structure]::ConvertFromObject($value)
    }

    static [notion_formula_date] ConvertFromObject($Value)
    {
        return [notion_formula_date]::new($Value.date)
    }
}

class notion_formula_number : notion_formula
{
    [Nullable[double]] $number

    notion_formula_number($value) : base([notion_formula_type]::number)
    {
        $this.number = $value
    }

    static [notion_formula_number] ConvertFromObject($Value)
    {
        return [notion_formula_number]::new($Value.number)
    }
}

class notion_formula_string : notion_formula
{
    [string] $string

    notion_formula_string($value) : base([notion_formula_type]::string)
    {
        $this.string = $value ?? [NullString]::Value
    }

    static [notion_formula_string] ConvertFromObject($Value)
    {
        return [notion_formula_string]::new($Value.string)
    }
}

# Notion could not calculate the formula, it depends on too many pages.
class notion_formula_unsupported : notion_formula
{
    [object] $unsupported = @{}

    notion_formula_unsupported() : base([notion_formula_type]::unsupported)
    {
    }

    static [notion_formula_unsupported] ConvertFromObject($Value)
    {
        return [notion_formula_unsupported]::new()
    }
}
