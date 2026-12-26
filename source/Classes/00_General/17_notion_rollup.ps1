class notion_rollup
# https://developers.notion.com/reference/page-property-values#rollup
{
    [notion_rollup_function_type] $function
    [notion_rollup_type] $type

    notion_rollup()
    {

    }

    # Factory method to create a new notion_rollup object
    static [notion_rollup] Create($type, $function, $data = $null)
    {
        $rollup_obj = $null
        switch ($type)
        {
            ([notion_rollup_type]::array)
            {
                if ($null -eq $data)
                {
                    $rollup_obj = [notion_rollup_array]::new()
                }
                else
                {
                    $rollup_obj = [notion_rollup_array]::new($data)
                }
            }
            ([notion_rollup_type]::date)
            {
                if ($null -eq $data)
                {
                    $rollup_obj = [notion_rollup_date]::new()
                }
                else
                {
                    $rollup_obj = [notion_rollup_date]::new($data)
                }
            }
            ([notion_rollup_type]::incomplete)
            {
                if ($null -eq $data)
                {
                    $rollup_obj = [notion_rollup_incomplete]::new()
                }
                else
                {
                    $rollup_obj = [notion_rollup_incomplete]::new($data)
                }
            }
            ([notion_rollup_type]::number)
            {
                if ($null -eq $data)
                {
                    $rollup_obj = [notion_rollup_number]::new()
                }
                else
                {
                    $rollup_obj = [notion_rollup_number]::new($data)
                }
            }
            ([notion_rollup_type]::unsupported)
            {
                if ($null -eq $data)
                {
                    $rollup_obj = [notion_rollup_unsupported]::new()
                }
                else
                {
                    $rollup_obj = [notion_rollup_unsupported]::new($data)
                }
            }
            default
            {
                throw [System.ArgumentException]::new("Unknown rollup type: '$type'")
            }
        }

        $rollup_obj.function = [Enum]::Parse([notion_rollup_function_type], $function)
        $rollup_obj.type = $type
        return $rollup_obj
    }

    # Factory method to convert from generic object to specific notion_rollup derived class
    static [notion_rollup] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_rollup])
        {
            return $Value
        }
        $rollup_obj = $null
        switch ($value.type)
        {
            "array"
            {
                $rollup_obj = [notion_rollup_array]::ConvertFromObject($Value)
            }
            "date"
            {
                $rollup_obj = [notion_rollup_date]::ConvertFromObject($Value)
            }
            "incomplete"
            {
                $rollup_obj = [notion_rollup_incomplete]::ConvertFromObject($Value)
            }
            "number"
            {
                $rollup_obj = [notion_rollup_number]::ConvertFromObject($Value)
            }
            "unsupported"
            {
                $rollup_obj = [notion_rollup_unsupported]::ConvertFromObject($Value)
            }
            default
            {
                throw [System.ArgumentException]::new("Unknown rollup type: '$($Value.type)'")
            }
        }
        $rollup_obj.function = [Enum]::Parse([notion_rollup_function_type], $Value.function)
        $rollup_obj.type = [Enum]::Parse([notion_rollup_type], $Value.type)
        return $rollup_obj
    }
}

class notion_rollup_array: notion_rollup
{
    # The values of the related pages, page properties without an id
    [PagePropertiesBase[]] $array = @()

    notion_rollup_array()
    {

    }

    notion_rollup_array($array)
    {
        $this.array = @(foreach ($item in $array) { [PagePropertiesBase]::ConvertFromObject($item) })
    }

    static [notion_rollup_array] ConvertFromObject($Value)
    {
        return [notion_rollup_array]::new($Value.array)
    }
}

class notion_rollup_date: notion_rollup
{
    [notion_date_page_property_structure] $date

    notion_rollup_date()
    {

    }

    notion_rollup_date($date)
    {
        $this.date = [notion_date_page_property_structure]::ConvertFromObject($date)
    }

    static [notion_rollup_date] ConvertFromObject($Value)
    {
        return [notion_rollup_date]::new($Value.date)
    }
}

class notion_rollup_incomplete: notion_rollup
{
    [object] $incomplete

    notion_rollup_incomplete()
    {

    }

    notion_rollup_incomplete($incomplete)
    {
        $this.incomplete = $incomplete
    }

    static [notion_rollup_incomplete] ConvertFromObject($Value)
    {
        return [notion_rollup_incomplete]::new($Value.incomplete)
    }
}

class notion_rollup_number: notion_rollup
{
    [Nullable[double]] $number

    notion_rollup_number()
    {

    }

    notion_rollup_number($number)
    {
        $this.number = $number
    }

    static [notion_rollup_number] ConvertFromObject($Value)
    {
        return [notion_rollup_number]::new($Value.number)
    }
}

class notion_rollup_unsupported: notion_rollup
{
    [object] $unsupported
    # The values of the related pages, only with Get-NotionPageProperty
    [PagePropertiesBase[]] $array = @()

    notion_rollup_unsupported()
    {

    }

    notion_rollup_unsupported($unsupported)
    {
        $this.unsupported = $unsupported
    }

    static [notion_rollup_unsupported] ConvertFromObject($Value)
    {
        $rollup_obj = [notion_rollup_unsupported]::new($Value.unsupported)
        $rollup_obj.array = @(foreach ($item in $Value.array) { [PagePropertiesBase]::ConvertFromObject($item) })
        return $rollup_obj
    }
}
