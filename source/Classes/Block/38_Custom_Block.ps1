class custom_block_data_source
{
    # The key declared by the custom block
    [string] $key
    [string] $data_source_id
    # Maps the keys of the custom block to the ids of the properties
    [object] $property_ids_by_key

    static [custom_block_data_source] ConvertFromObject($Value)
    {
        if ($Value -is [custom_block_data_source])
        {
            return $Value
        }
        $source = [custom_block_data_source]::new()
        $source.key = $Value.key ?? [NullString]::Value
        $source.data_source_id = $Value.data_source_id ?? [NullString]::Value
        $source.property_ids_by_key = $Value.property_ids_by_key
        return $source
    }
}

class custom_block_structure
{
    # Read only
    [string] $title
    [string] $definition_id
    [custom_block_data_source[]] $data_sources = @()

    static [custom_block_structure] ConvertFromObject($Value)
    {
        $custom = [custom_block_structure]::new()
        $custom.title = $Value.title ?? [NullString]::Value
        $custom.definition_id = $Value.definition_id ?? [NullString]::Value
        $custom.data_sources = @($Value.data_sources).Where({ $_ }).ForEach({ [custom_block_data_source]::ConvertFromObject($_) })
        return $custom
    }
}

class notion_custom_block : notion_block
# https://developers.notion.com/reference/block#custom-block
# Can only be read for now: there is no command that creates it.
{
    [notion_blocktype] $type = "custom_block"
    [custom_block_structure] $custom_block

    notion_custom_block()
    {
        $this.custom_block = [custom_block_structure]::new()
    }

    [bool] CanBeCreated()
    {
        return $false
    }

    static [notion_custom_block] ConvertFromObject($Value)
    {
        if ($Value -is [notion_custom_block])
        {
            return $Value
        }
        $custom_obj = [notion_custom_block]::new()
        $custom_obj.custom_block = [custom_block_structure]::ConvertFromObject($Value.custom_block)
        return $custom_obj
    }
}
