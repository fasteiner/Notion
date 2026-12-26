class to_do_structure : notion_text_block_structure
{
    [bool] $checked = $false

    to_do_structure() : base()
    {
    }

    to_do_structure($rich_text, [bool] $checked, $color) : base($rich_text, $color)
    {
        $this.checked = $checked
    }

    static [to_do_structure] ConvertFromObject($Value)
    {
        if ($Value -is [to_do_structure])
        {
            return $Value
        }
        $structure = [to_do_structure]::new()
        $structure.SetTextProperties($Value)
        $structure.checked = [bool]$Value.checked
        return $structure
    }
}

class notion_to_do_block : notion_block
# https://developers.notion.com/reference/block#to-do
{
    [notion_blocktype] $type = "to_do"
    [to_do_structure] $to_do

    notion_to_do_block()
    {
        $this.to_do = [to_do_structure]::new()
    }

    notion_to_do_block($rich_text)
    {
        $this.to_do = [to_do_structure]::new($rich_text, $false, "default")
    }

    notion_to_do_block($rich_text, [bool] $checked, $color)
    {
        $this.to_do = [to_do_structure]::new($rich_text, $checked, $color)
    }

    static [notion_to_do_block] ConvertFromObject ($Value)
    {
        $To_do_Obj = [notion_to_do_block]::new()
        $To_do_Obj.to_do = [to_do_structure]::ConvertFromObject($Value.to_do)
        return $To_do_Obj
    }
}
