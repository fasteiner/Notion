class notion_multi_select_database_property_structure
{
    # $null: not given, Notion keeps the options it has. An empty list removes them.
    [notion_multi_select_item[]] $options

    notion_multi_select_database_property_structure()
    {
    }

    
    notion_multi_select_database_property_structure($color, $name)
    {
        $this.options = @()
        $this.add([Enum]::Parse([notion_property_color], $color), $name)
    }

    add($color, $name)
    {
        [DatabasePropertiesBase]::AssertOptionLimit($this.options, "multi_select")
        $this.options += [notion_multi_select_item]::new([Enum]::Parse([notion_property_color], $color), $name)
    }

    # Adds an option with all its fields, for example @{ name = "High"; color = "red"; description = "Do it now" }
    [void] addOption($option)
    {
        [DatabasePropertiesBase]::AssertOptionLimit($this.options, "multi_select")
        $this.options += [notion_multi_select_option]::ConvertFromObject($option)
    }

    static [notion_multi_select_database_property_structure] ConvertFromObject($Value)
    {
        Write-Verbose "[notion_multi_select_database_property_structure]::ConvertFromObject($($Value | ConvertTo-Json -Depth 20))"
        $notion_multi_select_database_property_structure_obj = [notion_multi_select_database_property_structure]::new()
        if ($null -ne $Value.options)
        {
            $notion_multi_select_database_property_structure_obj.options = @(foreach ($option in $Value.options) { [notion_multi_select_option]::ConvertFromObject($option) })
        }
        return $notion_multi_select_database_property_structure_obj
    }

}


class notion_multi_select_database_property : DatabasePropertiesBase
# https://developers.notion.com/reference/property-object#multi-select
{
    [notion_multi_select_database_property_structure] $multi_select

    notion_multi_select_database_property() : base("multi_select")
    {
        $this.multi_select = [notion_multi_select_database_property_structure]::new()
    }

    notion_multi_select_database_property($color, $name) : base("multi_select")
    {
        $this.multi_select = [notion_multi_select_database_property_structure]::new($color, $name)
    }

    add([notion_property_color]$color, $name)
    {
        $this.multi_select.add($color, $name)
    }

    [void] addOption($option)
    {
        $this.multi_select.addOption($option)
    }

    [hashtable] ToRequest()
    {
        return @{ multi_select = [DatabasePropertiesBase]::GetOptionsRequest($this.multi_select.options) }
    }

    static [notion_multi_select_database_property] ConvertFromObject($Value)
    {
        Write-Verbose "[notion_multi_select_database_property]::ConvertFromObject($($Value | ConvertTo-Json -Depth 20))"
        $notion_multi_select_database_property_obj = [notion_multi_select_database_property]::new()
        $notion_multi_select_database_property_obj.multi_select = [notion_multi_select_database_property_structure]::ConvertFromObject($Value.multi_select)
        return $notion_multi_select_database_property_obj
    }
}
