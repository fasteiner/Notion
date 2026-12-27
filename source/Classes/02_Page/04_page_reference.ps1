class notion_page_reference{
    [string] $id

    notion_page_reference([string]$id)
    {
        $this.id = $id
    }

    static [notion_page_reference] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_page_reference])
        {
            return $Value
        }
        if ($Value -is [string])
        {
            return [notion_page_reference]::new($Value)
        }
        return [notion_page_reference]::new($Value.id)
    }
}
