class notion_heading_4_block : notion_heading_block
{
    [Heading_structure] $heading_4

    notion_heading_4_block() : base ("heading_4")
    {
        $this.heading_4 = [Heading_structure]::new()
    }

    notion_heading_4_block([Heading_structure] $heading_structure) : base("heading_4")
    {
        $this.heading_4 = $heading_structure
    }

    notion_heading_4_block($text) : base("heading_4")
    {
        $this.heading_4 = [Heading_structure]::new($text)
    }

    notion_heading_4_block($text, $color) : base("heading_4")
    {
        $this.heading_4 = [Heading_structure]::new($text, $color)
    }

    notion_heading_4_block($text, [bool] $is_toggleable) : base("heading_4")
    {
        $this.heading_4 = [Heading_structure]::new($text, $is_toggleable)
    }

    notion_heading_4_block($text, $color, [bool] $is_toggleable) : base("heading_4")
    {
        $this.heading_4 = [Heading_structure]::new($text, $color, $is_toggleable)
    }

    static [notion_heading_4_block] ConvertFromObject($Value)
    {
        $notion_heading_4_block = [notion_heading_4_block]::new([Heading_structure]::ConvertFromObject($Value.heading_4))
        return $notion_heading_4_block
    }
}
