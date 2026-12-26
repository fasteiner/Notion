class TableRow_structure
# https://developers.notion.com/reference/block#table-rows
{
    # One entry for each cell, each cell is an array of rich text objects
    [rich_text[][]] $cells = @()

    TableRow_structure()
    {
    }

    # Row from an array with one value for each cell, or from an object with the property cells
    # [TableRow_structure]::new(@("a", "b"))
    TableRow_structure([object] $object)
    {
        $values = $object
        if ($object -isnot [array] -and $null -ne $object.cells)
        {
            $values = $object.cells
        }
        foreach ($value in $values)
        {
            $this.AddCell($value)
        }
    }

    # Adds one cell. An array becomes one cell with several rich text objects, $null and "" an empty cell.
    [void] AddCell([object] $cellcontent)
    {
        [rich_text[]] $cell = @(
            foreach ($item in $cellcontent)
            {
                if ($null -eq $item -or ($item -is [string] -and $item -eq ""))
                {
                    continue
                }
                if ($item -is [string] -or $item -is [valuetype])
                {
                    [rich_text_text]::new([rich_text]::FormatValue($item))
                    continue
                }
                $richText = $item -is [rich_text] ? $item : [rich_text]::ConvertFromObject($item)
                if ($null -eq $richText)
                {
                    throw [System.ArgumentException]::new("The content of the cell cannot be read: a cell needs text or rich text objects.")
                }
                $richText
            }
        )
        # The comma keeps the cell together, otherwise each rich text object becomes a cell of its own
        $this.cells += , $cell
    }

    static [TableRow_structure] ConvertFromObject($Value)
    {
        return [TableRow_structure]::new($Value)
    }
}

class notion_table_row_block : notion_block
{
    [notion_blocktype] $type = "table_row"
    [TableRow_structure] $table_row

    notion_table_row_block()
    {
        $this.table_row = [TableRow_structure]::new()
    }

    notion_table_row_block([object] $object)
    {
        if ($object -is [array])
        {
            # if array of cells
            $this.table_row = [TableRow_structure]::new($object)
        }
        else
        {
            # if object with properties (full object)
            $this.table_row = [TableRow_structure]::ConvertFromObject($object)
        }
    }



    [PSCustomObject] ToRequest()
    {
        # A cell is a list of rich texts, an empty cell an empty list. Every cell has to be sent, else the row is too short.
        $cells = [System.Collections.Generic.List[object]]::new()
        foreach ($cell in $this.table_row.cells)
        {
            $texts = @($cell).Where({ $null -ne $_ -and -not ($_ -is [rich_text_text] -and [string]::IsNullOrEmpty($_.text.content)) })
            $requests = foreach ($text in $texts)
            {
                # A text that was created directly can be longer than the API allows
                foreach ($part in ($text -is [rich_text_text] ? [rich_text]::SplitText($text.text.content) : @($null)))
                {
                    $request = $text.ToRequest()
                    if ($null -ne $part)
                    {
                        $request.text.content = $part
                    }
                    $request
                }
            }
            $cells.Add([object[]]@($requests))
        }
        return [PSCustomObject]@{
            object    = "block"
            type      = "table_row"
            table_row = [PSCustomObject]@{ cells = $cells.ToArray() }
        }
    }

    static [notion_table_row_block] ConvertFromObject($Value)
    {
        $table_row_Obj = [notion_table_row_block]::new()
        $table_row_Obj.table_row = [TableRow_structure]::ConvertFromObject($Value.table_row)
        return $table_row_Obj
    }
}
