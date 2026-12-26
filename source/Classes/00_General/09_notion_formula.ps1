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
        $notion_fomula_obj = $null
        switch ($Value.type)
        {
            "boolean"
            {
                $notion_fomula_obj = [notion_formula_boolean]::ConvertFromObject($Value) 
            }
            "date"
            {
                $notion_fomula_obj = [notion_formula_date]::ConvertFromObject($Value) 
            }
            "number"
            {
                $notion_fomula_obj = [notion_formula_number]::ConvertFromObject($Value) 
            }
            "string"
            {
                $notion_fomula_obj = [notion_formula_string]::ConvertFromObject($Value) 
            }
            "unsupported"
            {
                $notion_fomula_obj = [notion_formula_unsupported]::ConvertFromObject($Value)
            }
            default
            { 
                Write-Error "Unknown formula type: $($Value.type)" -Category InvalidData -RecommendedAction "Check the formula type and try again. Supported types are boolean, date, number, string and unsupported."
            }
        }
        return $notion_fomula_obj
    }
}

class notion_formula_boolean : notion_formula
{
    # $null: the formula has no result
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
    # start, end and time zone like a date property; $null: the formula has no result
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
    # $null: the formula has no result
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
        # a string field turns $null into "": left unset, an empty result stays $null
        if ($null -ne $value)
        {
            $this.string = $value
        }
    }

    static [notion_formula_string] ConvertFromObject($Value)
    {
        return [notion_formula_string]::new($Value.string)
    }
}

class notion_formula_unsupported : notion_formula
# The API could not compute the result, e.g. because it depends on too many related pages.
{
    [object] $unsupported

    notion_formula_unsupported($value) : base([notion_formula_type]::unsupported)
    {
        $this.unsupported = $value
    }

    static [notion_formula_unsupported] ConvertFromObject($Value)
    {
        return [notion_formula_unsupported]::new($Value.unsupported)
    }
}
